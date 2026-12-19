import re
from dataclasses import dataclass

from . import config

# ── Módulo: catalog ──


@dataclass(frozen=True)
class Item:
    ident: str
    label: str
    desc: str
    default: bool


BLOCK = re.compile(r"^(CATALOG_[A-Z]+)=\(\n(.*?)^\)", re.S | re.M)
ENTRY = re.compile(r'"([^"]+)"')


def load_catalog() -> dict[str, list[Item]]:
    try:
        text = config.CATALOG_SH.read_text(encoding="utf-8")
    except OSError:
        return {}
    result: dict[str, list[Item]] = {}
    for name, body in BLOCK.findall(text):
        items = []
        for raw in ENTRY.findall(body):
            default = raw.startswith("+")
            parts = raw.lstrip("+").split("|", 2)
            if len(parts) == 3:
                items.append(Item(parts[0], parts[1], parts[2], default))
        result[name.removeprefix("CATALOG_").lower()] = items
    return result


def labels(catalog: dict[str, list[Item]], group: str, selected: list[str]) -> str:
    names = {i.ident: i.label for i in catalog.get(group, [])}
    return ", ".join(names.get(s, s) for s in selected) or "Ninguno"
