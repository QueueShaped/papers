"""Small exact checks for the agreement theorem in main.typ. Python 3.10+."""
from itertools import combinations, product


def walsh(values):
    out = list(values)
    h = 1
    while h < len(out):
        for i in range(0, len(out), 2*h):
            for j in range(i, i+h):
                a, b = out[j], out[j+h]
                out[j], out[j+h] = a+b, a-b
        h *= 2
    return out


def agreement_numerator(lam, f, q):
    # lam[0] is the common denominator for the Walsh moments of Z.
    # After transforming twice, t[x]/D = E[f(Y) | X=x].
    D = len(f)*lam[0]
    t = walsh([a*b for a, b in zip(lam, walsh(f))])
    return sum((D+u)**q+(D-u)**q for u in t)


def first_difference(a, b):
    supp = [s for s in range(1, len(a)) if a[s]]
    for size in range(4, len(supp)+1, 2):
        for C in combinations(supp, size):
            total = 0
            for s in C:
                total ^= s
            if total == 0 and sum(a[s] != b[s] for s in C) % 2:
                return size
    return None


def check_small():
    # Up to common positive magnitudes, all possible supports and relative
    # sign patterns in dimension three. Fix the first spectrum positive.
    n = 8
    fs = [[1 if i in ones else -1 for i in range(n)]
          for ones in combinations(range(n), n//2) if 0 in ones]
    covered = 0
    for v in product((-1, 0, 1), repeat=n-1):
        a = [n] + list(map(abs, v))
        b = [n] + list(v)
        r = first_difference(a, b)
        covered += r is not None
        for q in (2, 3, 4, 5, 6):
            detected = any(agreement_numerator(a, f, q) != agreement_numerator(b, f, q)
                           for f in fs)
            assert detected == (r is not None and r <= q)
    print(f"3 bits: {3**7} spectrum pairs, {covered} distinguishable, orders 2–6 pass")


def maj(x, size):
    return 1 if x.bit_count() <= size//2 else -1


def split_f(x, left, right):
    def pair(z, k):
        return int(maj(z & ((1 << (k-2))-1), k-2) < 0) + 2*((z >> (k-2)) & 1)
    t = pair(x, left) + 4*pair(x >> (left-1), right)
    return -1 if t in (0, 1, 2, 3, 4, 5, 8, 12) else 1


def check_circuit(C, d, f):
    assert not sum(f)
    spectrum = walsh(f)
    assert all(spectrum[s] for s in C)
    a = [len(C)+1] + [int(s in C) for s in range(1, 1 << d)]
    b = a.copy()
    b[C[-1]] *= -1
    assert min(walsh(a)) > 0 and min(walsh(b)) > 0
    assert first_difference(a, b) == len(C)
    for q in range(len(C)-1, len(C)+4):
        assert (agreement_numerator(a, f, q) != agreement_numerator(b, f, q)) == (q >= len(C))


def check_families():
    for r in range(4, 15, 2):
        d = r-1
        check_circuit([1 << i for i in range(d)] + [(1 << d)-1],
                      d, [maj(x, d) for x in range(1 << d)])
        for left in range(3, r-2, 2):
            right, d = r-left, r-2
            C = [1 << i for i in range(d)] + [(1 << (left-1))-1,
                                                ((1 << (right-1))-1) << (left-1)]
            check_circuit(C, d, [split_f(x, left, right) for x in range(1 << d)])
    print("Single circuits and all ordered splits through size 14 pass")


def check_four_bits():
    a = [7] + [int(s in (1, 2, 3, 4, 8, 12)) for s in range(1, 16)]
    b = a.copy()
    b[12] = -1
    f = [split_f(x, 3, 3) for x in range(16)]
    assert [walsh(f)[i] for i in (1, 2, 3, 4, 8, 12)] == [-4, -8, -4, -4, -8, -4]
    delta = agreement_numerator(a, f, 6) - agreement_numerator(b, f, 6)
    assert delta*120472576 == 45*16*(2*16*7)**6
    print("Four-bit witness: six-observer difference 45/120472576")


def direct(w, mask, q):
    # Direct enumeration with denominator 8 * sum(w)**q. No Fourier transforms.
    total = sum(w)
    return sum(t**q+(total-t)**q for x in range(8)
               for t in [sum(w[x ^ y] for y in range(8) if mask >> y & 1)])


def winners(w, q):
    scores = {m: direct(w, m, q) for m in range(256) if m.bit_count() == 4}
    best = max(scores.values())
    return {m for m, score in scores.items() if score == best}


def check_pair(a, c, den, k):
    # Nonconstant moments c/den, a/den, a/den, ±a/den.
    plus, minus = [walsh([den, c, a, 0, a, 0, 0, s*a]) for s in (1, -1)]
    assert min(plus+minus) > 0
    for i, j, l in product(range(8), repeat=3):
        def triple(w):
            return sum(w[x ^ i]*w[x ^ j]*w[x ^ l] for x in range(8))
        assert triple(plus) == triple(minus)
    first = {85, 170}
    majorities = {sum(1 << x for x in range(8) if (x ^ t).bit_count() >= 2)
                  for t in range(8)}
    for q in sorted({2, 3, k-1, k, k+1, 2*k}):
        assert winners(plus, q) == first
        assert winners(minus, q) == (first if q < k else majorities)
    return plus, minus


def check_switch():
    plus, minus = check_pair(100, 101, 500, 4)
    assert plus == [901, 499, 501, 499, 501, 499, 501, 99]
    assert minus == [701, 699, 701, 299, 701, 299, 301, 299]
    assert direct(plus, 170, 4) == direct(minus, 170, 4) == 319101175402496
    assert direct(plus, 232, 4) == 318162493542656
    assert direct(minus, 232, 4) == 319403581542656
    # Hold a = 1/8 fixed. Bisect on the sign at order k and stop
    # when order k-1 is strictly negative and order k strictly positive.
    a = 2**32
    den = 8*a
    for k in range(4, 65):
        lo, hi = a, 3*a
        while hi-lo > 1:
            c = (lo+hi)//2
            def gap(q):
                def phi(t):
                    return (2*den+t)**q+(2*den-t)**q
                return phi(c+3*a)+3*phi(c-a)-4*phi(2*c)
            if gap(k) <= 0:
                hi = c
            elif gap(k-1) >= 0:
                lo = c
            else:
                check_pair(a, c, den, k)
                break
        else:
            raise AssertionError(f"no switch found at order {k}")
    print("Exact three-bit example and prescribed switches 4 through 64 pass")


if __name__ == '__main__':
    check_small()
    check_families()
    check_four_bits()
    check_switch()
