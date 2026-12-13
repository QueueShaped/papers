"""Check which logs determine whether any accepted job went untaken."""

from itertools import chain, product


def bits(n):
    return product((0, 1), repeat=n)


def orders(n):
    # Facts are A0, T0, A1, T1, ... . The producer owns the even indices,
    # the worker owns the odd ones, and the queue records both per job.
    facts = tuple(range(2 * n))
    producer, worker = facts[::2], facts[1::2]
    adjacent = tuple(f for f in facts for _ in range(2))
    by_team = producer + worker + facts
    by_queue = tuple(chain.from_iterable((a, t, a, t) for a, t in zip(producer, worker)))
    # A cut is a number of switches read at a step boundary. We cannot
    # pause halfway through a team's batch or halfway through a pair.
    singles = range(4 * n + 1)
    return {
        "by team, whole batches": (by_team, (0, n, 2 * n, 4 * n)),
        "by team, single switches": (by_team, singles),
        "team order within each queue": (by_queue, singles),
        "by event": (adjacent, singles),
        "one pair per step": (adjacent, range(0, 4 * n + 1, 2)),
    }


def paired_controller(menu):
    """Only ok survives between steps. Both switches arrive together."""
    ok = 1
    for i in range(0, len(menu), 2):
        a, b = menu[i:i + 2]
        ok &= a | b
    return ok


def and_summaries(n, menu):
    """Keep one bit per side and queue saying whether it records both events."""
    producer, worker = menu[:n], menu[n:2 * n]
    accepted, taken = menu[2 * n::2], menu[2 * n + 1::2]
    return tuple((p & w, a & t)
                 for p, w, a, t in zip(producer, worker, accepted, taken))


def check_shortcut(n, table):
    if n == 1:
        # The queue records only Taken. Which log did the other teams keep?
        first, second = (1, 0, 0, 1), (0, 1, 0, 1)
        assert and_summaries(n, first) == and_summaries(n, second) == ((0, 0),)
        assert table[first] and not table[second]

    missed = 0
    for menu, safe in table.items():
        certified = all(outside or inside for outside, inside in and_summaries(n, menu))
        if certified:
            assert safe
        elif safe:
            missed += 1
        # One shared switch per queue forces its two settings to agree.
        if menu[2 * n::2] == menu[2 * n + 1::2]:
            assert certified == safe
    assert missed > 0
    print(f"{n} queue(s), AND shortcut misses {missed} of {sum(table.values())} safe plans")


def determines(worlds, order, menu):
    """Two worlds with identical selected logs must agree about loss."""
    answers = {}
    for facts, lost in worlds:
        logs = tuple(facts[f] for f, on in zip(order, menu) if on)
        answers.setdefault(logs, set()).add(lost)
    return all(len(possible) == 1 for possible in answers.values())


def truth_table(n, order):
    refused, lost, delivered = (0, 0), (1, 0), (1, 1)
    worlds = [(tuple(chain.from_iterable(jobs)), lost in jobs)
              for jobs in product((refused, lost, delivered), repeat=n)]
    table = {}
    for menu in bits(len(order)):
        table[menu] = determines(worlds, order, menu)
        covered = {f for f, on in zip(order, menu) if on}
        assert table[menu] == (covered == set(order))
    return table


def count_rows(table, width, cut):
    """Each prefix gives one row of answers over all remaining choices."""
    rows = {tuple(table[prefix + suffix] for suffix in bits(width - cut))
            for prefix in bits(cut)}
    return len(rows)


def predict(order, cut):
    left, right = set(order[:cut]), set(order[cut:])
    # Each split fact may still need its second copy. Once a pair closes,
    # one more row is possible: a missed fact makes every suffix fail.
    return 2 ** len(left & right) + int(bool(left - right))


def show_matrix(table):
    choices = [(0, 0), (1, 0), (0, 1), (1, 1)]
    print("Outside rows, inside columns. Both use neither, A, T, both.")
    for outside in choices:
        print(*(int(table[outside + inside]) for inside in choices))


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Run with assertions enabled.")
    for n in (1, 2):
        for name, (order, cuts) in orders(n).items():
            table = truth_table(n, order)
            if name == "by team, whole batches":
                check_shortcut(n, table)
                if n == 1:
                    show_matrix(table)
            if name == "one pair per step":
                for menu, safe in table.items():
                    assert paired_controller(menu) == safe
            counts = [count_rows(table, len(order), k) for k in cuts]
            assert counts == [predict(order, k) for k in cuts]
            if name == "team order within each queue":
                assert max(counts) == (4 if n == 1 else 5)
            print(f"{n} queue(s), {name}, rows by cut: {counts}")

    # Only the step boundaries, never the 2**44 menus.
    expected = {
        "by team, whole batches": 4_194_304,
        "by team, single switches": 4_194_304,
        "team order within each queue": 5,
        "by event": 3,
        "one pair per step": 2,
    }
    for name, (order, cuts) in orders(11).items():
        peak = max(predict(order, k) for k in cuts)
        assert peak == expected[name]
        memory = (peak - 1).bit_length()
        unit = "bit" if memory == 1 else "bits"
        print(f"11 queues, {name}, predicted peak: {peak:,} states, {memory} {unit}")
