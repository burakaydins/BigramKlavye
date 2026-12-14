"""Araştırma soruları için deneyler.

S1: Bigram modeli sonraki kelimeyi ilk 3 öneride hangi oranda bulur?
S2: Eğitim verisi büyüdükçe doğruluk ve uygulama dosyası boyutu nasıl değişir?

Kullanım: python3 experiments.py <leipzig-sentences.txt> <çıktı klasörü>
"""
import json
import os
import random
import sys
import time
from collections import Counter

from bigram import BOS, BigramModel, evaluate, read_leipzig, turkish_lower

SEED = 42
TEST_FRACTION = 0.10
TRAIN_SIZES = [10_000, 25_000, 50_000, 100_000, 200_000, None]  # None = tüm eğitim kümesi


def main(src: str, out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    t0 = time.time()
    sents = read_leipzig(src)
    # Leipzig dosyası alfabetik sıralı; rastgele karıştırmadan bölmek test kümesini bozar.
    random.Random(SEED).shuffle(sents)
    n_test = int(len(sents) * TEST_FRACTION)
    test, train_all = sents[:n_test], sents[n_test:]
    print(f"{len(sents)} cümle okundu ({time.time()-t0:.1f} sn); eğitim {len(train_all)}, test {len(test)}")

    # Türkçe küçük harf dönüşümünün etkisi (S: İ/I sorunu)
    demo = "İSTANBUL'DA IŞIKLI BİR GECE"
    lower_check = {"girdi": demo, "str.lower": demo.lower(), "turkish_lower": turkish_lower(demo)}

    results = []
    for size in TRAIN_SIZES:
        train = train_all if size is None else train_all[:size]
        t = time.time()
        m = BigramModel().fit(train)
        fit_s = time.time() - t
        t = time.time()
        ev = evaluate(m, test)
        ev_s = time.time() - t
        label = len(train)
        export_path = os.path.join(out_dir, f"bigram_top3_{label}.tsv")
        size_bytes = m.export_topk(export_path, k=3, min_count=2)
        exported_ctx = sum(1 for _ in open(export_path, encoding="utf-8")) - 1
        singletons = sum(1 for w, c in m.unigram.items() if c == 1)
        row = {
            "train_sentences": label,
            "train_tokens": m.token_count,
            "vocab": m.vocab_size,
            "hapax_share": singletons / m.vocab_size,
            "bigram_types": m.bigram_types,
            "export_contexts": exported_ctx,
            "export_kb": round(size_bytes / 1024, 1),
            "fit_s": round(fit_s, 2),
            "eval_s": round(ev_s, 2),
            **{k: (round(v, 4) if isinstance(v, float) else v) for k, v in ev.items()},
        }
        results.append(row)
        print(json.dumps(row, ensure_ascii=False))

    # En büyük modelle örnek tahminler ve hız
    m = BigramModel().fit(train_all)
    examples = {}
    for w in ["türkiye", "bir", "cumhurbaşkanı", "olarak", "son", "ilk", "yeni", "milli", "sağlık", "koronavirüs", "istanbul", "ve", BOS]:
        examples[w] = [(p, round(m.prob(w, p), 4)) for p in m.predict(w)]
    words = list(m.bigram.keys())
    t = time.perf_counter()
    for i in range(100_000):
        m.predict(words[i % len(words)])
    lookup_us = (time.perf_counter() - t) / 100_000 * 1e6

    # Eklemeli yapı: aynı köke ait farklı biçimler
    forms = Counter()
    for w, c in m.unigram.items():
        if w.startswith("türkiye"):
            forms[w] = c
    summary = {
        "corpus": os.path.basename(src),
        "sentences_used": len(sents),
        "test_sentences": len(test),
        "seed": SEED,
        "lowercase_check": lower_check,
        "results": results,
        "examples": examples,
        "python_lookup_us": round(lookup_us, 2),
        "turkiye_forms_count": len(forms),
        "turkiye_forms_top": forms.most_common(15),
    }
    with open(os.path.join(out_dir, "results.json"), "w", encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=2)
    print(json.dumps({k: summary[k] for k in ("examples", "python_lookup_us", "turkiye_forms_count", "turkiye_forms_top", "lowercase_check")}, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
