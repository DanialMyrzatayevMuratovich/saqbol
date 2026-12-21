"""Which rows must stay in the same cross-validation fold.

Most of the corpus is generated from templates and translated into English, so a
row has near-copies: its siblings from the same template, its translation, and
rows of other templates that translate into the same English sentence. If any of
them sits in the training folds, the test fold is partly memorised.

merge_datasets.py writes a `family` id for every row from the full
original -> English mapping. The trainers join that id with the template and the
`translated_from` link, so they stay correct for files written without it.
The Colab notebook (cell 8) keeps a copy of `template_of` and `template_families`:
change both places together.
"""

import hashlib
import re
from collections.abc import Iterable, Sequence


def template_of(text: str) -> str:
    """Collapse a message to the template it was generated from.

    Many rows differ only in digits, so a random split puts siblings on both
    sides and the score comes out far too high.
    """
    collapsed = re.sub(r"\d+", "#", text.lower())
    collapsed = re.sub(r"[^\w\s#]", "", collapsed)
    return re.sub(r"\s+", " ", collapsed).strip()


class _UnionFind:
    """Disjoint sets whose representative is the smallest key of the set.

    Picking the smallest key, not the first one seen, keeps the representative
    independent of row order, so a family id does not change when rows move.
    """

    def __init__(self) -> None:
        self.parent: dict[str, str] = {}

    def find(self, key: str) -> str:
        self.parent.setdefault(key, key)
        while self.parent[key] != key:
            self.parent[key] = self.parent[self.parent[key]]
            key = self.parent[key]
        return key

    def union(self, a: str, b: str) -> None:
        root_a, root_b = self.find(a), self.find(b)
        if root_a != root_b:
            low, high = sorted((root_a, root_b))
            self.parent[high] = low


def family_ids(texts: Sequence[str], links: Iterable[tuple[str, str]]) -> list[str]:
    """Return a stable family id per row.

    `links` are (original, translation) pairs. Every pair is used, including
    pairs whose translation was deduplicated away because another original
    already produced the same English sentence.
    """
    sets = _UnionFind()
    own = [template_of(text) for text in texts]
    for template in own:
        sets.find(template)
    for original, translation in links:
        sets.union(template_of(original), template_of(translation))
    return [_short_id(sets.find(template)) for template in own]


def template_families(
    texts: Sequence[str],
    originals: Sequence[str],
    families: Sequence[str] | None = None,
) -> list[str]:
    """Return one group id per row: rows that must stay in the same fold.

    A row joins every row with the same template, the row it was translated
    from (`originals`), and every row with the same `family` id. Any one of the
    three links is enough to put two rows in one group.
    """
    sets = _UnionFind()
    own = [template_of(text) for text in texts]
    for i, template in enumerate(own):
        sets.find(template)
        if originals[i]:
            sets.union(template, template_of(originals[i]))
        if families is not None and families[i]:
            sets.union(template, "family:" + families[i])
    return [sets.find(template) for template in own]


def _short_id(template: str) -> str:
    return hashlib.sha1(template.encode("utf-8")).hexdigest()[:12]
