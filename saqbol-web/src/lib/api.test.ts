import { afterEach, describe, expect, it, vi } from "vitest";

import { login } from "./api";

// Answers every fetch with this status and body, as the backend or a proxy would.
function serverAnswers(status: number, body: string) {
  vi.stubGlobal(
    "fetch",
    vi.fn(async () => new Response(body, { status, headers: { "Content-Type": "application/json" } })),
  );
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("login errors (BUG-08)", () => {
  it.each([
    [
      400,
      `{"error":"Key: 'LoginRequest.Phone' Error:Field validation for 'Phone' failed on the 'required' tag"}`,
      "Введите телефон и пароль",
    ],
    [401, `{"error":"invalid phone or password"}`, "Неверный телефон или пароль"],
    [429, `{"error":"rate limit exceeded"}`, "Слишком много попыток входа. Подождите минуту."],
    [500, `{"error":"failed to login"}`, "Сервер временно недоступен. Попробуйте позже."],
    [502, "<html>Bad Gateway</html>", "Сервер временно недоступен. Попробуйте позже."],
    [503, "", "Сервер временно недоступен. Попробуйте позже."],
    [404, `{"error":"not found"}`, "Не удалось войти. Попробуйте ещё раз."],
  ])("HTTP %i shows the dashboard's own Russian text", async (status, body, expected) => {
    serverAnswers(status, body);

    await expect(login("+77000000001", "secret1")).rejects.toThrow(expected);
  });

  it("never shows the server's own error text", async () => {
    serverAnswers(400, `{"error":"Key: 'LoginRequest.Password' Error:Field validation"}`);

    const error = await login("+77000000001", "").catch((err: Error) => err);

    expect(error).toBeInstanceOf(Error);
    expect((error as Error).message).not.toMatch(/Key:|Error:|LoginRequest/);
  });

  it("explains a network failure instead of 'Failed to fetch'", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => {
        throw new TypeError("Failed to fetch");
      }),
    );

    await expect(login("+77000000001", "secret1")).rejects.toThrow(
      "Нет связи с сервером. Проверьте интернет и попробуйте ещё раз.",
    );
  });
});
