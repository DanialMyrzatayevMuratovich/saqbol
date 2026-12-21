"""Orchestrator logic: step selection, skipping, failure handling, exit codes and executable resolution
(no real toolchains run)."""

import io
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from _load import load

pl = load("saq_pipeline", "scripts/pipeline.py")


def fake_pipeline(fail_fast=False):
    return pl.Pipeline("demo", "test pipeline", (
        pl.Step("backend:vet", ("go", "vet"), "backend", needs=("go",), hint="install Go"),
        pl.Step("backend:test", ("go", "test"), "backend", needs=("go",)),
        pl.Step("web:test", ("npm", "test"), "web", needs=("npm",), needs_paths=("node_modules",), hint="npm ci"),
        pl.Step("ml:test", ("python", "-m", "pytest"), "ml", probe=("python", "-c", "import pytest")),
    ), fail_fast=fail_fast)


class Recorder:
    """Fake runner: records the steps it was asked to run and returns preset exit codes."""

    def __init__(self, codes=None):
        self.codes = codes or {}
        self.ran = []

    def __call__(self, step, cwd, log_path):
        self.ran.append(step.name)
        code = self.codes.get(step.name, 0)
        log_path.write_text("".join(f"line {i}\n" for i in range(40)) + f"exit {code}\n", encoding="utf-8")
        return code


class PipelineTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        for d in ("backend", "web/node_modules", "ml"):
            (self.root / d).mkdir(parents=True)
        self.logs = self.root / "logs"
        self.logs.mkdir()
        self.lines = []

    def tearDown(self):
        self.tmp.cleanup()

    def run_it(self, pipeline, steps=None, runner=None, which=lambda tool: f"/usr/bin/{tool}",
               probe=lambda cmd, cwd: True, **kw):
        runner = runner or Recorder()
        results = pl.run_pipeline(pipeline, list(steps or pipeline.steps), self.root, self.logs, runner=runner,
                                  which=which, probe=probe, out=self.lines.append, **kw)
        return results, runner

    def statuses(self, results):
        return {r.step: r.status for r in results}

    def test_all_steps_pass(self):
        results, runner = self.run_it(fake_pipeline())
        self.assertEqual(runner.ran, ["backend:vet", "backend:test", "web:test", "ml:test"])
        self.assertEqual(set(self.statuses(results).values()), {"ok"})
        self.assertEqual(pl.exit_code(results), 0)

    def test_missing_tool_is_skipped_with_hint_not_failed(self):
        results, runner = self.run_it(fake_pipeline(), which=lambda tool: None if tool == "go" else "/bin/x")
        st = self.statuses(results)
        self.assertEqual(st["backend:vet"], "skip")
        self.assertEqual(st["backend:test"], "skip")
        self.assertIn("go not found (install Go)", results[0].detail)
        self.assertEqual(runner.ran, ["web:test", "ml:test"])
        self.assertEqual(pl.exit_code(results), 0)

    def test_missing_path_and_failed_probe_skip(self):
        (self.root / "web/node_modules").rmdir()
        results, _ = self.run_it(fake_pipeline(), probe=lambda cmd, cwd: False)
        st = self.statuses(results)
        self.assertEqual(st["web:test"], "skip")
        self.assertIn("node_modules missing", results[2].detail)
        self.assertEqual(st["ml:test"], "skip")
        self.assertIn("dependencies not installed", results[3].detail)

    def test_missing_app_directory_skips(self):
        (self.root / "ml").rmdir()
        results, _ = self.run_it(fake_pipeline())
        self.assertEqual(self.statuses(results)["ml:test"], "skip")

    def test_failure_keeps_going_by_default_and_exits_1(self):
        results, runner = self.run_it(fake_pipeline(), runner=Recorder({"backend:test": 2}))
        self.assertEqual(runner.ran, ["backend:vet", "backend:test", "web:test", "ml:test"])
        failed = [r for r in results if r.status == "fail"]
        self.assertEqual([r.step for r in failed], ["backend:test"])
        self.assertEqual(failed[0].detail, "exit 2")
        self.assertEqual(len(failed[0].tail), pl.TAIL_LINES)
        self.assertEqual(failed[0].tail[-1], "exit 2")
        self.assertTrue(any("FAIL" in line and "backend:test" in line for line in self.lines))
        self.assertEqual(pl.exit_code(results), 1)

    def test_fail_fast_pipeline_stops_after_first_failure(self):
        results, runner = self.run_it(fake_pipeline(fail_fast=True), runner=Recorder({"backend:vet": 1}))
        self.assertEqual(runner.ran, ["backend:vet"])
        self.assertEqual(self.statuses(results)["ml:test"], "not-run")
        self.assertEqual(pl.exit_code(results), 1)

    def test_command_line_flag_overrides_pipeline_default(self):
        _, runner = self.run_it(fake_pipeline(fail_fast=True), runner=Recorder({"backend:vet": 1}),
                                fail_fast=False)
        self.assertEqual(len(runner.ran), 4)

    def test_timeout_is_reported(self):
        results, _ = self.run_it(fake_pipeline(), runner=Recorder({"ml:test": 124}))
        self.assertEqual(results[-1].detail, "timed out")

    def test_runner_os_error_is_a_failure_not_a_crash(self):
        def broken(step, cwd, log_path):
            raise FileNotFoundError("go")
        results, _ = self.run_it(fake_pipeline(), runner=broken)
        self.assertEqual(results[0].status, "fail")
        self.assertEqual(results[0].detail, "exit 127")

    def test_dry_run_runs_nothing(self):
        results, runner = self.run_it(fake_pipeline(), dry_run=True)
        self.assertEqual(runner.ran, [])
        self.assertEqual(pl.exit_code(results), 0)
        self.assertTrue(all(line.lstrip().startswith("would") for line in self.lines))

    def test_select_by_group_and_step(self):
        p = fake_pipeline()
        self.assertEqual([s.name for s in pl.select(p, {"backend"}, set())], ["backend:vet", "backend:test"])
        self.assertEqual([s.name for s in pl.select(p, set(), {"backend", "ml:test"})], ["web:test"])
        self.assertEqual([s.name for s in pl.select(p, {"backend"}, {"backend:vet"})], ["backend:test"])
        with self.assertRaises(ValueError):
            pl.select(p, {"frontend"}, set())

    def test_summary_counts(self):
        rs = [pl.Result("a", "ok"), pl.Result("b", "fail"), pl.Result("c", "skip"), pl.Result("d", "not-run")]
        self.assertEqual(pl.summary(rs, 1.0), "1 ok, 1 failed, 1 skipped, 1 not run in 1.0s")


class RealProcessTest(unittest.TestCase):
    """run_process with the current Python interpreter: exit codes, logs and timeouts."""

    def test_exit_code_output_and_timeout(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "x.log"
            step = pl.Step("t:ok", (sys.executable, "-c", "print('hello'); raise SystemExit(3)"))
            self.assertEqual(pl.run_process(step, Path(tmp), log), 3)
            self.assertIn("hello", log.read_text(encoding="utf-8"))
            slow = pl.Step("t:slow", (sys.executable, "-c", "import time; time.sleep(30)"), timeout=1)
            self.assertEqual(pl.run_process(slow, Path(tmp), log), 124)


NPM_CMD = r"C:\Program Files\nodejs\npm.CMD"
FLUTTER_BAT = r"C:\src\flutter\bin\flutter.bat"


def windows_which(tool):
    """shutil.which() as it answers on Windows, where npm and flutter are .CMD/.bat wrappers."""
    return {"npm": NPM_CMD, "flutter": FLUTTER_BAT}.get(tool)


class FakePopen:
    """Stands in for subprocess.Popen in verbose mode: records argv and kwargs, prints one line."""

    calls = []

    def __init__(self, argv, **kwargs):
        FakePopen.calls.append((argv, kwargs))
        self.stdout = io.StringIO("fake output\n")

    def wait(self):
        return 0

    def kill(self):
        pass


class WindowsWrapperTest(unittest.TestCase):
    """Steps launch the executable shutil.which() resolved, not the bare name (npm.CMD, flutter.bat)."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.log = self.dir / "x.log"
        FakePopen.calls = []

    def tearDown(self):
        self.tmp.cleanup()

    def test_resolve_argv(self):
        self.assertEqual(pl.resolve_argv(("npm", "run", "lint"), windows_which), (NPM_CMD, "run", "lint"))
        self.assertEqual(pl.resolve_argv(("flutter", "analyze"), windows_which), (FLUTTER_BAT, "analyze"))
        exe = str(self.dir / "venv" / "python")
        self.assertEqual(pl.resolve_argv((exe, "-V"), windows_which), (exe, "-V"))  # a path is kept as is
        with self.assertRaises(FileNotFoundError):
            pl.resolve_argv(("go", "vet"), windows_which)

    def test_normal_mode_launches_resolved_wrapper(self):
        step = pl.Step("web:lint", ("npm", "run", "lint"))
        with mock.patch.object(pl.subprocess, "run", return_value=mock.Mock(returncode=0)) as run:
            self.assertEqual(pl.run_process(step, self.dir, self.log, which=windows_which), 0)
        argv = run.call_args.args[0]
        self.assertEqual(tuple(argv), (NPM_CMD, "run", "lint"))
        self.assertFalse(run.call_args.kwargs.get("shell", False))
        self.assertIn(f"$ {NPM_CMD} run lint", self.log.read_text(encoding="utf-8"))

    def test_verbose_mode_launches_resolved_wrapper(self):
        step = pl.Step("mobile:analyze", ("flutter", "analyze"))
        with mock.patch.object(pl.subprocess, "Popen", FakePopen), mock.patch("builtins.print"):
            self.assertEqual(pl.run_process(step, self.dir, self.log, verbose=True, which=windows_which), 0)
        argv, kwargs = FakePopen.calls[0]
        self.assertEqual(tuple(argv), (FLUTTER_BAT, "analyze"))
        self.assertFalse(kwargs.get("shell", False))

    def test_arguments_are_passed_unchanged(self):
        step = pl.Step("mobile:apk", ("flutter", "build", "apk", "--dart-define=API_BASE_URL=http://a b&c"))
        with mock.patch.object(pl.subprocess, "run", return_value=mock.Mock(returncode=0)) as run:
            pl.run_process(step, self.dir, self.log, which=windows_which)
        self.assertEqual(tuple(run.call_args.args[0])[1:], step.cmd[1:])

    def test_missing_executable_is_exit_127(self):
        step = pl.Step("backend:vet", ("go", "vet"))
        for verbose in (False, True):
            def runner(s, cwd, log, verbose=verbose):
                return pl.run_process(s, cwd, log, verbose=verbose, which=windows_which)
            with self.subTest(verbose=verbose), mock.patch.object(pl.subprocess, "run") as run, \
                    mock.patch.object(pl.subprocess, "Popen", FakePopen):
                results = pl.run_pipeline(pl.Pipeline("demo", "", (step,)), [step], self.dir, self.dir,
                                          runner=runner, out=lambda line: None)
            run.assert_not_called()
            self.assertEqual(FakePopen.calls, [])
            self.assertEqual((results[0].status, results[0].detail), ("fail", "exit 127"))

    def test_probe_launches_resolved_wrapper(self):
        with mock.patch.object(pl.subprocess, "run", return_value=mock.Mock(returncode=0)) as run:
            self.assertTrue(pl.probe_ok(("npm", "--version"), self.dir, which=windows_which))
        self.assertEqual(tuple(run.call_args.args[0]), (NPM_CMD, "--version"))
        self.assertFalse(pl.probe_ok(("go", "version"), self.dir, which=windows_which))

    def test_real_process_runs_the_resolved_path_in_both_modes(self):
        # "saq-wrapper" exists on no PATH; only the resolved interpreter path makes it runnable.
        which = lambda tool: sys.executable if tool == "saq-wrapper" else None  # noqa: E731
        step = pl.Step("t:wrapped", ("saq-wrapper", "-c", "print('wrapped ok')"))
        self.assertEqual(pl.run_process(step, self.dir, self.log, which=which), 0)
        self.assertIn("wrapped ok", self.log.read_text(encoding="utf-8"))
        with mock.patch("builtins.print"):
            self.assertEqual(pl.run_process(step, self.dir, self.log, verbose=True, which=which), 0)
        self.assertIn("wrapped ok", self.log.read_text(encoding="utf-8"))


class DefinitionsTest(unittest.TestCase):
    def test_repo_pipelines_are_well_formed(self):
        ps = pl.pipelines(pl.ROOT, env={"API_BASE_URL": "http://10.0.2.2:8080"})
        self.assertEqual(set(ps), {"checks", "ml", "apk"})
        self.assertEqual([s.name for s in ps["ml"].steps], ["ml:merge", "ml:train", "ml:evaluate"])
        self.assertTrue(ps["ml"].fail_fast)
        self.assertEqual(ps["apk"].required_env, ("API_BASE_URL",))
        self.assertIn("--dart-define=API_BASE_URL=http://10.0.2.2:8080", ps["apk"].steps[-1].cmd)
        self.assertEqual(ps["apk"].steps[-1].probe, ())
        for p in ps.values():
            names = [s.name for s in p.steps]
            self.assertEqual(len(names), len(set(names)), p.name)
            for s in p.steps:
                self.assertTrue((pl.ROOT / s.cwd).is_dir(), s.name)

    def test_apk_refuses_an_api_url_with_shell_characters(self):
        for bad in ("http://10.0.2.2:8080&calc", "http://a b", "http://x|y", "ftp://10.0.2.2", "10.0.2.2:8080"):
            step = pl.pipelines(pl.ROOT, env={"API_BASE_URL": bad})["apk"].steps[-1]
            self.assertNotEqual(step.probe, (), bad)
            self.assertFalse(pl.probe_ok(step.probe, pl.ROOT), bad)
        for good in ("http://10.0.2.2:8080", "https://saqbol.example.kz/api", "http://192.168.1.5:8080/"):
            self.assertEqual(pl.pipelines(pl.ROOT, env={"API_BASE_URL": good})["apk"].steps[-1].probe, (), good)

    def test_cli_rejects_unknown_pipeline_and_missing_env(self):
        self.assertEqual(pl.main(["run", "nope"]), 2)
        import os
        old = os.environ.pop("API_BASE_URL", None)
        try:
            self.assertEqual(pl.main(["run", "apk"]), 2)
        finally:
            if old is not None:
                os.environ["API_BASE_URL"] = old
        self.assertEqual(pl.main(["run", "checks", "--only", "frontend"]), 2)


if __name__ == "__main__":
    unittest.main()
