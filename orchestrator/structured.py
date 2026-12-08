"""
Structured-output helpers for LLM agents.

The orchestrator cannot trust a local LLM to return perfectly valid JSON:
models wrap it in markdown, add trailing commas, use smart quotes or mix
Italian prose with the payload. This module centralises extraction, light
repair and schema validation so every agent consumes typed data instead of
raw text.

Nothing here is game-specific: it is the "contract layer" between the LLM and
the workspace.
"""
from __future__ import annotations

import ast
import json
import re
from typing import Any, Dict, Iterable, List, Optional, Sequence, Tuple, Union


# ---------------------------------------------------------------------------
# JSON extraction / repair
# ---------------------------------------------------------------------------

_FENCE_RE = re.compile(r"```(?:json|JSON|javascript|js)?\s*(.*?)```", re.DOTALL)
_TRAILING_COMMA_RE = re.compile(r",(\s*[}\]])")
_LINE_COMMENT_RE = re.compile(r"(^|\s)//[^\n]*")
_BLOCK_COMMENT_RE = re.compile(r"/\*.*?\*/", re.DOTALL)


def _strip_bom(text: str) -> str:
    return text.lstrip("\ufeff").strip()


def _balanced_json_values(text: str) -> Iterable[str]:
    """Yields every complete top-level {...} or [...] group found in text."""
    start = None
    depth = 0
    in_string = False
    escape = False
    quote = ""
    for i, ch in enumerate(text):
        if in_string:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == quote:
                in_string = False
            continue

        if ch in ('"', "'"):
            in_string = True
            quote = ch
            continue

        if ch in "{[":
            if depth == 0:
                start = i
            depth += 1
        elif ch in "}]":
            depth -= 1
            if depth == 0 and start is not None:
                yield text[start:i + 1]
                start = None
            if depth < 0:
                depth = 0
                start = None


def _repair_json_text(raw: str) -> str:
    text = _strip_bom(raw)
    # Smart quotes often survive an LLM round-trip.
    text = (
        text.replace("\u201c", '"')
        .replace("\u201d", '"')
        .replace("\u2018", "'")
        .replace("\u2019", "'")
        .replace("\u00ab", '"')
        .replace("\u00bb", '"')
    )
    # Remove JS comments only when the text looks like JSON with comments.
    text = _BLOCK_COMMENT_RE.sub("", text)
    text = _LINE_COMMENT_RE.sub(r"\1", text)
    # Trailing commas before } or ].
    for _ in range(3):
        text = _TRAILING_COMMA_RE.sub(r"\1", text)
    # Python booleans occasionally leak from prompt examples.
    text = re.sub(r"\bTrue\b", "true", text)
    text = re.sub(r"\bFalse\b", "false", text)
    text = re.sub(r"\bNone\b", "null", text)
    return text.strip()


def _loads_once(candidate: str) -> Optional[Any]:
    try:
        return json.loads(candidate)
    except Exception:
        pass
    repaired = _repair_json_text(candidate)
    try:
        return json.loads(repaired)
    except Exception:
        pass
    # Last resort: Python literal (dict/list/scalars). Never executes code.
    try:
        value = ast.literal_eval(repaired)
        if isinstance(value, (dict, list)):
            return value
    except Exception:
        pass
    return None


def extract_json(text: str) -> Optional[Any]:
    """Extracts the first parsable JSON object or array from an LLM response."""
    if not text or not isinstance(text, str):
        return None

    candidates: List[str] = []
    for match in _FENCE_RE.finditer(text):
        block = match.group(1).strip()
        if block:
            candidates.append(block)
    candidates.append(text)

    for candidate in candidates:
        cleaned = candidate.strip()
        if not cleaned:
            continue
        # Fast path: the whole candidate is JSON.
        parsed = _loads_once(cleaned)
        if parsed is not None:
            return parsed
        # Otherwise scan balanced groups (largest first: the root object).
        groups = list(_balanced_json_values(cleaned))
        for group in sorted(groups, key=len, reverse=True):
            parsed = _loads_once(group)
            if parsed is not None:
                return parsed
    return None


def extract_json_object(text: str) -> Optional[Dict[str, Any]]:
    value = extract_json(text)
    return value if isinstance(value, dict) else None


# ---------------------------------------------------------------------------
# Declarative schema validation
# ---------------------------------------------------------------------------

Number = Union[int, float]


def _is_number(value: Any) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def validate_schema(data: Any, schema: Dict[str, Any], path: str = "$") -> List[str]:
    """Validates `data` against a small JSON-schema-like description.

    Supported keys:
      type: object|array|string|integer|number|boolean|any|enum
      required: list[str]              (object)
      properties: dict[str, schema]    (object)
      items: schema                    (array)
      values: list                     (enum)
      min_items / max_items            (array)
      min / max                        (number/integer)
      min_len / max_len                (string)
      nullable: bool
      pattern: str                     (string, re.search)
    """
    errors: List[str] = []
    if data is None:
        if schema.get("nullable"):
            return errors
        errors.append(f"{path}: valore nullo non ammesso")
        return errors

    expected = schema.get("type", "any")
    if expected == "any":
        return errors

    if expected == "enum":
        values = schema.get("values", [])
        if data not in values:
            errors.append(f"{path}: '{data}' non e uno dei valori ammessi {values}")
        return errors

    if expected == "object":
        if not isinstance(data, dict):
            errors.append(f"{path}: atteso oggetto, ricevuto {type(data).__name__}")
            return errors
        for key in schema.get("required", []):
            if key not in data or data[key] in (None, ""):
                errors.append(f"{path}.{key}: campo obbligatorio mancante")
        properties = schema.get("properties", {})
        for key, sub_schema in properties.items():
            if key in data and data[key] is not None:
                errors.extend(validate_schema(data[key], sub_schema, f"{path}.{key}"))
        return errors

    if expected == "array":
        if not isinstance(data, list):
            errors.append(f"{path}: attesa lista, ricevuto {type(data).__name__}")
            return errors
        if "min_items" in schema and len(data) < schema["min_items"]:
            errors.append(f"{path}: servono almeno {schema['min_items']} elementi")
        if "max_items" in schema and len(data) > schema["max_items"]:
            errors.append(f"{path}: massimo {schema['max_items']} elementi")
        item_schema = schema.get("items")
        if item_schema:
            for idx, item in enumerate(data):
                errors.extend(validate_schema(item, item_schema, f"{path}[{idx}]"))
        return errors

    if expected == "string":
        if not isinstance(data, str):
            errors.append(f"{path}: attesa stringa, ricevuto {type(data).__name__}")
            return errors
        if "min_len" in schema and len(data.strip()) < schema["min_len"]:
            errors.append(f"{path}: stringa troppo corta (min {schema['min_len']})")
        if "max_len" in schema and len(data) > schema["max_len"]:
            errors.append(f"{path}: stringa troppo lunga (max {schema['max_len']})")
        if "pattern" in schema and not re.search(schema["pattern"], data):
            errors.append(f"{path}: formato non valido")
        return errors

    if expected == "integer":
        if isinstance(data, bool) or not isinstance(data, int):
            if isinstance(data, float) and data.is_integer():
                data = int(data)
            else:
                errors.append(f"{path}: atteso intero, ricevuto {type(data).__name__}")
                return errors
        if "min" in schema and data < schema["min"]:
            errors.append(f"{path}: {data} < minimo {schema['min']}")
        if "max" in schema and data > schema["max"]:
            errors.append(f"{path}: {data} > massimo {schema['max']}")
        return errors

    if expected == "number":
        if not _is_number(data):
            errors.append(f"{path}: atteso numero, ricevuto {type(data).__name__}")
            return errors
        if "min" in schema and data < schema["min"]:
            errors.append(f"{path}: {data} < minimo {schema['min']}")
        if "max" in schema and data > schema["max"]:
            errors.append(f"{path}: {data} > massimo {schema['max']}")
        return errors

    if expected == "boolean":
        if not isinstance(data, bool):
            errors.append(f"{path}: atteso booleano, ricevuto {type(data).__name__}")
        return errors

    return errors


# ---------------------------------------------------------------------------
# Coercion helpers (LLMs are creative with types)
# ---------------------------------------------------------------------------

def to_int(value: Any, default: int, minimum: Optional[int] = None, maximum: Optional[int] = None) -> int:
    if isinstance(value, bool) or value is None:
        result = default
    elif isinstance(value, (int, float)):
        result = int(value)
    elif isinstance(value, str):
        match = re.search(r"-?\d+", value.replace(".", ""))
        result = int(match.group(0)) if match else default
    elif isinstance(value, dict):
        result = next((to_int(v, default) for v in value.values() if _is_number(v)), default)
    else:
        result = default
    if minimum is not None:
        result = max(minimum, result)
    if maximum is not None:
        result = min(maximum, result)
    return result


def to_float(value: Any, default: float, minimum: Optional[float] = None, maximum: Optional[float] = None) -> float:
    if isinstance(value, bool) or value is None:
        result = default
    elif isinstance(value, (int, float)):
        result = float(value)
    elif isinstance(value, str):
        match = re.search(r"-?\d+(?:\.\d+)?", value)
        result = float(match.group(0)) if match else default
    elif isinstance(value, dict):
        result = next((to_float(v, default) for v in value.values() if _is_number(v)), default)
    else:
        result = default
    if minimum is not None:
        result = max(minimum, result)
    if maximum is not None:
        result = min(maximum, result)
    return round(result, 3)


def to_str(value: Any, default: str, max_len: int = 160) -> str:
    if isinstance(value, str):
        text = value.strip()
    elif value is None:
        text = ""
    elif isinstance(value, (int, float, bool)):
        text = str(value)
    else:
        text = default
    text = re.sub(r"\s+", " ", text).strip()
    return (text or default)[:max_len]


def slugify(value: str) -> str:
    return re.sub(r"[^a-zA-Z0-9_]", "_", str(value).strip()).strip("_").lower()


def identifier(value: str, fallback: str = "feature") -> str:
    slug = slugify(value)
    if not slug:
        slug = fallback
    if slug[0].isdigit():
        slug = f"f_{slug}"
    return slug


def parse_object_list(value: Any) -> List[Dict[str, Any]]:
    """Normalises a model response that ought to be a list of objects."""
    if isinstance(value, list):
        return [v for v in value if isinstance(v, dict)]
    if isinstance(value, dict):
        for key in ("items", "tasks", "results", "entries", "list"):
            if isinstance(value.get(key), list):
                return [v for v in value[key] if isinstance(v, dict)]
        return [value]
    return []


def truncate(text: str, limit: int) -> str:
    text = (text or "").strip()
    if len(text) <= limit:
        return text
    return text[: max(0, limit - 3)].rstrip() + "..."
