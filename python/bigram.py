"""Türkçe bigram dil modeli: temizleme, sayım, olasılık, tahmin ve dışa aktarım."""
from __future__ import annotations

import math
import re
from collections import Counter, defaultdict

BOS = "<s>"
EOS = "</s>"
NUM = "<sayı>"

# Türkçe harfler dahil kelime; içte kesme işareti (Ankara'da) ve tire korunur.
_TOKEN_RE = re.compile(r"[a-zçğıöşüâîû0-9]+(?:['’\-][a-zçğıöşüâîû0-9]+)*")


def turkish_lower(text: str) -> str:
    """str.lower() Türkçede yanlıştır: 'I'.lower() -> 'i', 'İ'.lower() -> 'i̇' (iki karakter).
    Önce I/İ elle dönüştürülür, sonra genel küçültme yapılır."""
    return text.replace("I", "ı").replace("İ", "i").lower()


def tokenize(sentence: str) -> list[str]:
    tokens = _TOKEN_RE.findall(turkish_lower(sentence).replace("’", "'"))
    return [NUM if t[0].isdigit() else t for t in tokens]


def read_leipzig(path: str) -> list[list[str]]:
    """Leipzig biçimi: 'id<TAB>cümle'. En az 3 kelimelik cümleler tutulur."""
    out = []
    with open(path, encoding="utf-8") as f:
        for line in f:
            _, _, sent = line.rstrip("\n").partition("\t")
            toks = tokenize(sent)
            if len(toks) >= 3:
                out.append(toks)
    return out


class BigramModel:
    def __init__(self) -> None:
        self.unigram: Counter[str] = Counter()          # C(w), bağlam olarak
        self.bigram: dict[str, Counter[str]] = defaultdict(Counter)  # C(w_{n-1}, w_n)
        self.token_count = 0

    def fit(self, sentences: list[list[str]]) -> "BigramModel":
        for toks in sentences:
            seq = [BOS, *toks, EOS]
            for prev, cur in zip(seq, seq[1:]):
                self.bigram[prev][cur] += 1
                self.unigram[prev] += 1
            self.token_count += len(toks)
        self._vocab = {w for w in self.unigram if w != BOS} | {EOS}
        # Bilinmeyen bağlam için geri çekilme: en sık kelimeler.
        self._fallback = [w for w, _ in self.unigram.most_common(10) if w not in (BOS, NUM)][:3]
        return self

    @property
    def vocab_size(self) -> int:
        return len(self._vocab)

    @property
    def bigram_types(self) -> int:
        return sum(len(c) for c in self.bigram.values())

    def prob(self, prev: str, cur: str) -> float:
        """MLE: P(w_n | w_{n-1}) = C(w_{n-1} w_n) / C(w_{n-1})."""
        c = self.unigram.get(prev, 0)
        return self.bigram[prev][cur] / c if c else 0.0

    def prob_laplace(self, prev: str, cur: str) -> float:
        """Add-1: (C(w_{n-1} w_n) + 1) / (C(w_{n-1}) + V)."""
        return (self.bigram.get(prev, Counter()).get(cur, 0) + 1) / (self.unigram.get(prev, 0) + self.vocab_size)

    def predict(self, prev: str, k: int = 3) -> list[str]:
        nxt = self.bigram.get(prev)
        if not nxt:
            return self._fallback[:k]
        # EOS ve <sayı> klavyede önerilecek kelime değil.
        best = [w for w, _ in nxt.most_common(k + 2) if w not in (EOS, NUM)][:k]
        for w in self._fallback:          # k'dan az devam varsa doldur
            if len(best) >= k:
                break
            if w not in best:
                best.append(w)
        return best

    def export_topk(self, path: str, k: int = 3, min_count: int = 2) -> int:
        """Uygulamaya gömülecek dosya: 'önceki<TAB>k1:p1<TAB>k2:p2<TAB>k3:p3'.
        Yalnızca en az min_count kez görülen bağlamlar yazılır (budama). Dosya boyutunu döndürür."""
        lines = ["#fallback\t" + "\t".join(f"{w}:0" for w in self._fallback)]
        for prev, c in self.unigram.items():
            if c < min_count:
                continue
            preds = self.predict(prev, k)
            ps = "\t".join(f"{w}:{self.prob(prev, w):.4f}" for w in preds)
            lines.append(f"{prev}\t{ps}")
        data = "\n".join(lines) + "\n"
        with open(path, "w", encoding="utf-8") as f:
            f.write(data)
        return len(data.encode("utf-8"))


def evaluate(model: BigramModel, sentences: list[list[str]], k: int = 3) -> dict:
    """Her konumda önceki kelimeye bakıp gerçek sonraki kelimeyi tahmin eder.
    Hedef: test cümlesindeki her kelime (ilk kelime <s> bağlamıyla)."""
    hit1 = hitk = hitk_stem = n = oov = unseen_ctx = 0
    log_prob = 0.0
    for toks in sentences:
        seq = [BOS, *toks]
        for prev, cur in zip(seq, seq[1:]):
            if cur == NUM:
                continue
            n += 1
            if cur not in model._vocab:
                oov += 1
            if prev not in model.bigram:
                unseen_ctx += 1
            preds = model.predict(prev, k)
            hit1 += bool(preds) and preds[0] == cur
            hitk += cur in preds
            # Yaklaşık kök eşleşmesi: ilk 5 harf aynıysa (ör. 'ankara' ~ 'ankara'da').
            hitk_stem += any(p[:5] == cur[:5] for p in preds)
            log_prob += math.log2(model.prob_laplace(prev, cur))
    return {
        "positions": n,
        "top1": hit1 / n,
        f"top{k}": hitk / n,
        f"top{k}_stem5": hitk_stem / n,
        "oov_rate": oov / n,
        "unseen_context_rate": unseen_ctx / n,
        "perplexity_laplace": 2 ** (-log_prob / n),
    }
