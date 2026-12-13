"""Exact checks for two binary prefix codes used in series.

The fine symbol is a two-bit loss mask. Verdict 1 means at least one
loss, so a verdict word p stands for 3**popcount(p) fine words.
Run with Python 3.10 or later and assertions enabled.
"""

from argparse import ArgumentParser
from bisect import bisect_right
from collections import Counter
from functools import cache
from heapq import heapify, heappop, heappush
from itertools import permutations, product
from math import comb


def huffman(weights, *, merges=None):
    """Minimize sum(weights[p] * 2**b[p]) and recover every depth b[p]."""
    m = len(weights)
    heap = [(w, i) for i, w in enumerate(weights)]
    heapify(heap)
    parent = [0] * (2 * m - 1)
    for root in range(m, len(parent)):
        u, left = heappop(heap)
        v, right = heappop(heap)
        if merges is not None:
            merges.append((left, right, u, v))
        parent[left] = parent[right] = root
        heappush(heap, (2 * (u + v), root))
    depths = [0] * len(parent)
    for i in reversed(range(len(parent) - 1)):
        depths[i] = depths[parent[i]] + 1
    return heap[0][0], depths[:m]


def grouped_optimum(groups):
    """Same merges as huffman, taking (weight, multiplicity) pairs."""
    heap = list(groups)
    heapify(heap)
    while True:
        u, count = heappop(heap)
        # All copies of u are minimal. Each pair can be merged before
        # any resulting parent of weight 4*u is eligible for selection.
        pairs, odd = divmod(count, 2)
        if pairs:
            heappush(heap, (4 * u, pairs))
        if odd:
            if not heap:
                return u
            v, copies = heappop(heap)
            if copies > 1:
                heappush(heap, (v, copies - 1))
            heappush(heap, (2 * (u + v), 1))


def price(n):
    """Compute the root weight without materialising all 2**n leaves."""
    return grouped_optimum((3**r, comb(n, r)) for r in range(n + 1))


def late_lower_bound(n):
    """Charge OR if #00 >= #11, and AND otherwise, to bound the shared tree.

    Under OR take r red lights. Of those r reports, j are 11 and the
    other r-j are 01 or 10. The n-r green reports must be 00. Under
    AND exchange 00 with 11 and red with green, excluding ties.
    """
    total = charged = 0
    for strict in (False, True):
        groups = []
        for r in range(n + 1):
            limit = min(r, n - r - int(strict))
            weight = sum(comb(r, j) * 2**(r - j) for j in range(limit + 1))
            if weight:  # Omitting unused leaves only weakens the lower bound.
                copies = comb(n, r)
                groups.append((weight, copies))
                charged += weight * copies
        if n <= 4:
            # Cross-check the formula by actually partitioning the batches.
            counts = Counter(classify(masks)[0]
                             for masks in product(range(4), repeat=n)
                             if masks.count(0) >= masks.count(3) + int(strict))
            assert sorted(counts.values()) == sorted(w for w, c in groups for _ in range(c))
        total += grouped_optimum(groups)
    assert charged == 4**n
    return total


class Code:
    """Canonical code with a consecutive range of words for each group."""

    def __init__(self, lengths, counts):
        self.lengths = lengths
        self.counts = counts
        self.starts = [0] * len(lengths)
        self.ranges = []
        end = prev = 0
        for p in sorted(range(len(lengths)), key=lengths.__getitem__):
            width = lengths[p]
            assert width > 0 and counts[p] > 0
            start = end << (width - prev)
            self.starts[p] = start
            self.ranges.append((width, start, p))
            end, prev = start + counts[p], width
            assert end <= 1 << width  # Kraft inequality in integer units

    def encode(self, p, index=0):
        assert 0 <= index < self.counts[p]
        return format(self.starts[p] + index, f"0{self.lengths[p]}b")

    def decode(self, bits):
        """Read one word, checking each prefix without a length header."""
        value = 0
        for length, bit in enumerate(bits, 1):
            value = (value << 1) | int(bit)
            pos = bisect_right(self.ranges, (length, value, len(self.counts))) - 1
            if pos >= 0:
                width, start, p = self.ranges[pos]
                if length == width and value < start + self.counts[p]:
                    return p, value - start, length
        raise ValueError("incomplete or unused codeword")


def classify(masks):
    """Index the nonzero masks within their verdict group in base three."""
    p = index = 0
    for mask in masks:
        p = 2 * p + bool(mask)
        if mask:
            index = 3 * index + mask - 1
    return p, index


def expand(n, p, index):
    masks = [0] * n
    for i in reversed(range(n)):
        if p & 1:
            index, digit = divmod(index, 3)
            masks[i] = digit + 1
        p >>= 1
    assert p == index == 0
    return masks


def check_first_wire(first, *, display=False):
    """Read the opening message one bit short, then try both endings."""
    counts = Counter()
    for width, count in zip(first.lengths, first.counts):
        counts[width] += count
    assert counts[16] == 4 and counts[17] == 129
    assert max(counts) == 25 and sum(counts.values()) == 2**22
    batch = [0, 1] + [0] * 9
    prefix = first.encode(*classify(batch))[:-1]
    assert prefix == "0000000001000001"
    if display:
        print(f"\n{counts[16]} batches use 16 bits and {counts[17]} use 17 bits.")
        print(f"After {prefix}, two possible endings remain.")
    for bit, expected in [("0", [0, 0, 3] + [0] * 8), ("1", batch)]:
        # Both children are complete words. No longer word can start here.
        p, index, used = first.decode(prefix + bit + "00000")
        reports = expand(11, p, index)
        assert used == 17 and reports == expected
        if display:
            print(f"  {bit} →", " ".join(f"{r:02b}" for r in reports))


def check_archive(*, display=False):
    """Keep the original lights fixed and vary what tomorrow's caller may ask."""
    # 01, 10 and 11 all turn a light red. The high bit records short-test loss.
    answers = Counter(tuple(m >> 1 for m in batch)
                      for batch in product((1, 2, 3), repeat=11))
    assert sum(answers.values()) == 177_147
    assert {row[1] for row in answers} == {0, 1}
    for k in range(12):
        assert len({row[:k] for row in answers}) == 2**k
    assert answers[(0,) * 11] == 1

    # Admission requires short-test success. The lights now specify the
    # long results, so the investigator recovers both rows from one picture.
    pictures = set()
    for batch in product((0, 1), repeat=11):
        lights, _ = classify(batch)
        first = f"{lights:011b}"
        assert tuple(int(bit, 2) for bit in first) == batch
        pictures.add(first)
    assert len(pictures) == 2**11
    if display:
        print(f"\nAll red: {sum(answers.values()):,} batches, {len(answers):,} short-test patterns.")
        print("Extra memory: 1 bit for queue 2, 11 for any queue, 0 with admission.")
        print("Admitted batches: 11 lights on each wire, 22 bits total.")


def show_example():
    """Reconstruct the first drawing from the two rows of test outcomes."""
    short, long = "00000000000", "01000000000"
    batch = [int(s + t, 2) for s, t in zip(short, long, strict=True)]
    n = len(batch)
    pattern, index = classify(batch)
    print("Short test ", short)
    print("Long test  ", long)
    print("Batch      ", " ".join(f"{m:02b}" for m in batch))
    print("Lights     ", f"{pattern:0{n}b}")

    weights = [3 ** p.bit_count() for p in range(1 << n)]
    merges = []
    optimum, b = huffman(weights, merges=merges)
    k = (optimum - 1).bit_length()
    first = Code([k - d for d in b], weights)
    second = Code(b, [1] * len(b))
    check_first_wire(first, display=True)
    print(f"\nThe marked picture starts with weight {weights[pattern]}.")
    marked, depth = pattern, 0
    for root, (left, right, u, v) in enumerate(merges, start=len(weights)):
        if marked in (left, right):
            marked = root
            depth += 1
            print(f"{depth:2}. 2 × ({u:,} + {v:,}) = {2 * (u + v):,}")
    assert marked == len(weights) + len(merges) - 1
    assert depth == b[pattern] == 15 and k == 32
    print(f"\nDashboard gets {depth} bits. Runner gets {k} − {depth} = {k - depth} bits.")

    for label, code, offset in [("Runner", first, index), ("Dashboard", second, 0)]:
        width = code.lengths[pattern]
        blocked = sum(count << (width - size)
                      for count, size in zip(code.counts, code.lengths) if size < width)
        earlier = sum(code.counts[p] for p in range(pattern) if code.lengths[p] == width)
        number = blocked + earlier + offset
        word = code.encode(pattern, offset)
        assert word == f"{number:0{width}b}"
        print(f"{label}: {blocked:,} blocked + {earlier + offset:,} earlier = {number:,} → {word}")

    print("\nQueue 2   Runner sends        Investigator sends")
    for i in range(weights[pattern]):
        source = expand(n, pattern, i)
        packet = first.encode(*classify(source))
        p, ordinal, used = first.decode(packet)
        relay = expand(n, p, ordinal)
        assert relay == source and used == len(packet)
        forwarded = second.encode(classify(relay)[0])
        assert second.decode(forwarded) == (pattern, 0, depth)
        assert len(packet) + len(forwarded) == k
        print(f"   {source[1]:02b}     {packet}   {forwarded}")
    check_archive(display=True)


@cache
def profiles(leaves):
    """All sorted leaf-depth tuples of full binary trees of this size."""
    if leaves == 1:
        return {(0,)}
    return {tuple(sorted(d + 1 for d in a + b))
            for i in range(1, leaves // 2 + 1)
            for a in profiles(i) for b in profiles(leaves - i)}


def brute_force(weights):
    """Check both hops independently of the Huffman merge and Kraft bounds."""
    verdict_depths = {b for shape in profiles(len(weights)) for b in permutations(shape)}
    best_m = min(sum(w << d for w, d in zip(weights, b)) for b in verdict_depths)
    best_k = sum(weights) + len(weights)
    for b in verdict_depths:
        # For a fixed pair of trees, swapping any two similarly ordered
        # lengths to pair the largest with the smallest cannot hurt.
        costs = sorted((d for w, d in zip(weights, b) for _ in range(w)), reverse=True)
        for a in profiles(sum(weights)):
            best_k = min(best_k, max(x + y for x, y in zip(a, costs)))
    return best_m, best_k


def check_late(source, first, second, k):
    """Send one tagged packet before learning whether to answer OR or AND."""
    n = len(source)
    flipped = [mask ^ 3 for mask in source]
    packet = min(("0" + first.encode(*classify(source)),
                  "1" + first.encode(*classify(flipped))), key=len)
    p, index, used = first.decode(packet[1:] + "01")
    relay = expand(n, p, index)
    if packet[0] == "1":
        relay = [mask ^ 3 for mask in relay]
    assert 1 + used == len(packet) and relay == source

    # For AND, complement both the inputs to OR and the resulting verdicts.
    for query in ("OR", "AND"):
        inputs = relay if query == "OR" else [mask ^ 3 for mask in relay]
        forwarded = second.encode(classify(inputs)[0])
        answer, _, used = second.decode(forwarded + "01")
        if query == "AND":
            answer ^= (1 << n) - 1
        expected = 0
        for mask in source:
            expected = 2 * expected + (mask != 0 if query == "OR" else mask == 3)
        assert answer == expected and used == len(forwarded)
        assert len(packet) + len(forwarded) <= k + 1


def check_eleven(first, second, k):
    check_first_wire(first)
    check_archive()
    weights = first.counts
    a, b = first.lengths, second.lengths
    # The opening drawing and the two extreme batches in the essay.
    for batch, pair in [
        ([0, 1] + [0] * 9, ("00000000010000011", "111111111111101")),
        ([0] * 11, ("0000000000000000", "1111111111111110")),
        ([1] * 11, ("1111100011011100100001010", "0000000")),
    ]:
        p, index = classify(batch)
        assert (first.encode(p, index), second.encode(p)) == pair

    # Reserve one child of the root for all-clear. All other words gain a bit.
    forced = 2 * (weights[0] + huffman(weights[1:])[0])
    assert 1 << k < forced == 8_395_425_026 <= 1 << (k + 1)

    # With the first flag fixed to 0 for OR or 1 for AND, the second
    # flag chooses between two copies of the ten-report groups.
    half = huffman(weights[:1 << 10] * 2)[0]
    assert 1 << k < 2 * half == 4_460_635_136

    # AND is a subset of OR. Within a pair every batch has the same costs.
    pairs = 0
    for either in range(1 << 11):
        both = either
        while True:
            flipped = both ^ ((1 << 11) - 1)
            tagged = 1 + min(a[either], a[flipped])
            assert tagged + max(b[either], b[flipped]) == k + 1
            pairs += 1
            if not both:
                break
            both = (both - 1) & either
    assert pairs == 3**11


def check(n, *, exhaustive=False):
    weights = [3 ** p.bit_count() for p in range(1 << n)]
    assert sum(weights) == 4**n
    optimum, b = huffman(weights)
    assert price(n) == optimum
    k = (optimum - 1).bit_length()
    a = [k - d for d in b]
    assert sum(w << d for w, d in zip(weights, b)) == optimum
    depth = max(b)
    assert sum(1 << (depth - d) for d in b) == 1 << depth
    assert sum(w << (k - d) for w, d in zip(weights, a)) == optimum
    assert 1 << (k - 1) < optimum <= 1 << k

    # Compare with equal-sized fibres, two fine symbols per verdict.
    balanced = [2**n] * (2**n)
    assert huffman(balanced)[0] == 1 << (3 * n)
    if n <= 2:
        assert brute_force(weights) == (optimum, k)
        assert brute_force(balanced) == (1 << (3 * n), 3 * n)
    if n <= 4:
        assert late_lower_bound(n) <= 1 << (3 * n)

    first = Code(a, weights)
    second = Code(b, [1] * len(b))
    if n == 11:
        # The all-green and all-red examples attain the two wire peaks.
        assert (a[0], b[0]) == (16, 16)
        assert (a[-1], b[-1]) == (25, 7)
        assert (max(a), max(b)) == (25, 16)
        check_eleven(first, second, k)
    for p, count in enumerate(weights):
        # Exhaust short blocks. For longer ones test both ends of each range.
        for index in range(count) if n <= 4 or exhaustive else {0, count - 1}:
            source = expand(n, p, index)
            assert classify(source) == (p, index)
            packet = first.encode(*classify(source))
            group, ordinal, used = first.decode(packet + "01")
            relay = expand(n, group, ordinal)
            assert used == len(packet) and relay == source
            forwarded = second.encode(classify(relay)[0])
            assert second.decode(forwarded + "01") == (p, 0, len(forwarded))
            assert len(packet) + len(forwarded) == k
            if n <= 4:
                check_late(source, first, second, k)
    print(n, optimum, k, 3 * n, 3 * n - k)
    return optimum, k


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Run with assertions enabled.")
    parser = ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--all-eleven", action="store_true",
                      help="round-trip all 4,194,304 batches of eleven reports")
    mode.add_argument("--example", action="store_true",
                      help="trace the 17-bit and 15-bit messages from the opening drawing")
    args = parser.parse_args()
    if args.example:
        show_example()
        raise SystemExit(0)
    print("n M K balanced_K saved_bits")
    results = {n: check(n, exhaustive=args.all_eleven and n == 11) for n in range(1, 13)}
    assert next(n for n, (_, k) in results.items() if k < 3 * n) == 11
    assert results[11] == (4197876352, 32)
    hundred = (price(100) - 1).bit_length()
    assert hundred == 291
    # The lower bound exceeds the 291-bit tree by between 1.6% and 1.7%.
    assert 1016 * 2**hundred < 1000 * late_lower_bound(100) < 1017 * 2**hundred
    print("11 queues: 32 bits in advance, 33 with a one-bit all-clear or a late rule.")
    print(f"100 queues: {hundred} bits in advance, {hundred + 1} with a late rule.")
    if args.all_eleven:
        print("All 4,194,304 batches of eleven reports decoded in 32 bits each.")
