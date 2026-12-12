from __future__ import annotations

from lexicon.model import Entry, Example, SentencePair, Translation
from lexicon.normalization import clean_text, has_mojibake, looks_vietnamese, normalize_lemma
from lexicon.registry import load_registry, validate_registry
from lexicon.sources import fvdp, oewn, tatoeba
from lexicon import validation as v


# ------------------------------------------------------------- chuẩn hóa
def test_normalization_keeps_vietnamese_and_hyphens():
    assert clean_text("  Ngân hàng  ") == "Ngân hàng"
    # NFD → NFC: "ế" tổ hợp thành một ký tự.
    assert clean_text("tiếng") == "tiếng"
    assert normalize_lemma("Mother-in-Law") == "mother-in-law"
    assert normalize_lemma("don’t") == "don't"
    # Biến thể Anh/Mỹ KHÔNG gộp.
    assert normalize_lemma("colour") != normalize_lemma("color")


def test_language_and_mojibake_detection():
    assert looks_vietnamese("Tôi phải đi ngủ.")
    assert not looks_vietnamese("I must go to sleep.")
    assert has_mojibake("Ã¡ hỏng")
    assert not has_mojibake("đàm phán")


# -------------------------------------------------------------- kiểm tra
def test_validation_rules():
    e = Entry("en", "", "", "s")
    assert v.worst(v.check_entry(e)) == "rejected"
    t = Translation("sen_x", "vi", "okay", "s")
    issues = v.check_translation(t, "okay")
    assert [i.rule for i in issues] == ["translation_equals_headword"]
    assert v.worst(issues) == "review"  # không tự xóa
    assert v.worst(v.check_translation(Translation("s", "vi", "bờ sông", "s"), "bank")) == "accepted"
    assert v.worst(v.check_example(Example("o", "a", "s"))) == "rejected"
    same = SentencePair("s", "Hello", "Hello", "1", "2")
    assert v.worst(v.check_pair(same)) == "rejected"
    odd = SentencePair("s", "Hello there, how are you doing today my friend?", "Chào", "1", "2")
    assert "length_ratio" in [i.rule for i in v.check_pair(odd)]


# ------------------------------------------------------------- bộ đọc
def test_fvdp_parser_preserves_blocks_tags_examples_and_idioms(fixtures):
    batches = list(fvdp.parse(fixtures["fvdp"], "fvdp"))
    entries = [e for b in batches for e in b.entries]
    lemmas = [e.lemma for e in entries]
    # Hai khối "bank" (đồng hình) cùng entry_id; thành ngữ là mục riêng.
    assert lemmas.count("bank") == 2
    assert "to bank on" in lemmas
    bank_id = next(e.entry_id for e in entries if e.lemma == "bank")
    assert all(e.entry_id == bank_id for e in entries if e.lemma == "bank")
    rel = [r for b in batches for r in b.relations]
    assert any(r.kind == "phrase" and r.target == "to bank on" for r in rel)
    tr = {t.text for b in batches for t in b.translations}
    assert {"bờ (sông, hồ, kênh, lạch, ruộng...)", "nhà ngân hàng", "đắp bờ (để ngăn)"} <= tr
    # "tin cậy vào" thuộc thành ngữ, không phải nghĩa của "bank".
    idiom_id = next(e.entry_id for e in entries if e.lemma == "to bank on")
    idiom_senses = {s.sense_id for b in batches for s in b.senses if s.entry_id == idiom_id}
    assert any(t.text == "tin cậy vào" and t.sense_id in idiom_senses for b in batches for t in b.translations)
    neg = next(s for b in batches for s in b.senses if s.labels)
    assert neg.labels == ("thương nghiệp", "chính trị")
    assert neg.pos == "verb"
    ex = next(x for b in batches for x in b.examples if x.text == "to negotiate a treaty")
    assert ex.translation == "đàm phán để ký một hiệp ước"
    assert any(p.ipa == "/bæɳk/" for b in batches for p in b.pronunciations)


def test_oewn_parser_definitions_relations(fixtures):
    batches = list(oewn.parse(fixtures["oewn"], "oewn"))
    senses = [s for b in batches for s in b.senses]
    bank = [s for s in senses if s.source_ref.startswith("bank%")]
    assert [s.definition for s in bank] == [
        "sloping land (especially the slope beside a body of water)",
        "a financial institution that accepts deposits",
    ]
    rels = [(r.kind, r.target) for b in batches for r in b.relations]
    assert ("synonym", "depository financial institution") in rels
    assert ("synonym", "color") in rels
    assert ("antonym", "bad") in rels
    assert any(p.ipa == "/bæŋk/" for b in batches for p in b.pronunciations)


def test_tatoeba_parser_streams_only_linked_sentences(fixtures):
    pairs = [p for b in tatoeba.parse(fixtures["tatoeba_en_vi"], "t") for p in b.pairs]
    assert len(pairs) == 5
    assert pairs[0].en == "I must go to sleep." and pairs[0].vi == "Tôi phải đi ngủ."
    assert all(p.en != "unused" for p in pairs)


def test_fvdp_cross_references_are_relations_not_translations(tmp_path):
    # Gặp thật ở anhviet109K: "@paintable … - xem paint" (~9 nghìn mục).
    p = tmp_path / "x.txt"
    p.write_text("@paintable\n*  tính từ\n- xem paint\n\n@red\n*  tính từ\n- đỏ\n", encoding="utf-8")
    batches = list(fvdp.parse({"x": p}, "fvdp"))
    translations = [t.text for b in batches for t in b.translations]
    relations = [(r.kind, r.target) for b in batches for r in b.relations]
    assert "xem paint" not in translations
    assert ("see", "paint") in relations
    assert "paintable" in [e.lemma for b in batches for e in b.entries]
    assert translations == ["đỏ"]


def test_english_side_not_flagged_for_common_vietnamese_words():
    # Gặp thật ở Tatoeba: "On the farm, horses eat hay." ("hay", "cho" cũng là
    # từ tiếng Việt) — trước đây bị đánh dấu nhầm.
    pair = SentencePair("s", "On the farm, horses eat hay.", "Ở trang trại, ngựa ăn cỏ khô.", "1", "2")
    assert v.check_pair(pair) == []
    assert v.check_entry(Entry("en", "cho", "cho", "s")) == []
    assert [i.rule for i in v.check_entry(Entry("en", "Arlêng đường", "x", "s"))] == ["lemma_looks_vietnamese"]


# ------------------------------------------------------------- sổ nguồn
def test_real_registry_is_consistent():
    reg = load_registry()
    assert validate_registry(reg) == []
    # Nguồn chưa rõ giấy phép KHÔNG được phân phối.
    assert not reg["fvdp"].is_distributable
    assert not reg["ipadict_en_uk"].is_distributable
    assert reg["oewn"].is_distributable
    assert reg["oxford_3000_5000"].status == "excluded"


def test_registry_validation_catches_unsafe_distribution(sources):
    from dataclasses import replace

    bad = replace(sources["oewn"], license={"id": "X", "commercial_use": "unresolved", "redistribution": "yes"})
    problems = validate_registry({"oewn": bad})
    assert any("commercial_use" in p for p in problems)
    assert any("ghi nguồn" in p for p in problems)
