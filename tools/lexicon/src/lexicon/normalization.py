"""Chuẩn hóa chữ: Unicode, khoảng trắng, dấu nháy, khóa tra từ.

Nguyên tắc: giữ nguyên chữ hiển thị (`lemma`), chỉ tạo thêm khóa chuẩn hóa
(`normalized_lemma`) để liên kết và tra cứu. Không bỏ dấu tiếng Việt, không
tách cụm từ.
"""

from __future__ import annotations

import re
import unicodedata

_WS = re.compile(r"\s+")
_APOSTROPHES = str.maketrans({"’": "'", "‘": "'", "ʼ": "'", "`": "'"})
_DASHES = str.maketrans({"‐": "-", "‑": "-", "‒": "-", "–": "-"})

# Chữ cái chỉ có trong tiếng Việt (có dấu) — dùng để nhận ra chuỗi tiếng Việt.
_VI_CHARS = set(
    "àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ"
)
_VI_COMMON = {
    "và", "của", "là", "có", "không", "một", "người", "cái", "sự", "làm", "những",
    "các", "cho", "được", "với", "trong", "để", "ra", "đi", "này", "khi", "thì",
    "bị", "nhà", "con", "việc", "đã", "sẽ", "rất", "như", "ở", "hay",
}

# Dấu hiệu chữ bị hỏng mã hóa (UTF-8 đọc thành Latin-1, ký tự thay thế).
_MOJIBAKE = re.compile("Ã[\u0080-¿]|Ä[\u0080-¿]|á»|Æ°|�")


def clean_text(text: str) -> str:
    """NFC, gom khoảng trắng, chuẩn dấu nháy và gạch nối."""
    text = unicodedata.normalize("NFC", text)
    text = text.translate(_APOSTROPHES).translate(_DASHES)
    text = text.replace(" ", " ")
    return _WS.sub(" ", text).strip()


def normalize_lemma(lemma: str) -> str:
    """Khóa liên kết: chữ thường, khoảng trắng đơn, giữ dấu nháy và gạch nối.

    "Mother-in-law", "mother-in-law" → cùng khóa; "colour" và "color" KHÁC khóa
    (biến thể Anh/Mỹ giữ riêng, nối bằng quan hệ `variant` nếu nguồn cung cấp).
    """
    return clean_text(lemma).lower()


def vietnamese_score(text: str) -> float:
    """0–1: mức độ chuỗi trông như tiếng Việt."""
    letters = [c for c in text.lower() if c.isalpha()]
    if not letters:
        return 0.0
    vi = sum(1 for c in letters if c in _VI_CHARS)
    words = re.findall(r"\w+", text.lower())
    common = sum(1 for w in words if w in _VI_COMMON)
    return min(1.0, vi / len(letters) * 4 + (common / max(1, len(words))))


def looks_vietnamese(text: str) -> bool:
    return vietnamese_score(text) >= 0.15


def has_vietnamese_letters(text: str) -> bool:
    """Có chữ cái mang dấu tiếng Việt (đ, ư, ơ, ạ…), không tính é/à/ô của tiếng
    Pháp. Dùng để kiểm tra vế TIẾNG ANH: chỉ từ thường gặp như "hay", "cho" không
    đủ bằng chứng."""
    french_like = set("àâçéèêëîïôûùüÿ")
    return any(c in _VI_CHARS and c not in french_like for c in text.lower())


def has_mojibake(text: str) -> bool:
    return bool(_MOJIBAKE.search(text))
