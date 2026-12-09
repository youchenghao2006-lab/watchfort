"""The sixteen-bar watch cue, in 4/4 at 92 BPM. Offsets are quarter notes."""


# The erhu calls D–G–A across the gate and lands on E after the downbeat.
# Its later high D belongs to the same phrase, stretched across two bars.
ERHU = (
    # bar, offset, pitch, duration, gain
    (1, 0, "d4", 1.18, .34), (1, 1.5, "g4", .68, .30),
    (1, 2.5, "a4", 1.32, .36), (2, .5, "e4", 1.85, .34),
    (3, 3.5, "a3", .42, .24), (4, 0, "d4", 1.68, .33),
    (4, 2.25, "e4", .57, .28), (4, 3, "g4", .80, .31),
    (5, 0, "a4", 1.18, .36), (5, 1.5, "c5", .64, .34),
    (5, 2.5, "a4", 1.06, .33), (6, .5, "g4", .86, .31),
    (6, 1.75, "e4", 1.54, .33),
    (8, 0, "g4", 1.08, .34), (8, 1.5, "e4", .75, .29),
    (8, 2.5, "d4", 1.13, .32),
    (10, 2.5, "a3", .68, .23), (10, 3.5, "d4", .42, .27),
    (11, 0, "d4", .87, .34), (11, 1.5, "g4", .68, .33),
    (11, 2.5, "a4", .94, .36), (12, .5, "e4", 1.54, .33),
    (13, 0, "a4", .86, .34), (13, 1, "c5", .65, .33),
    (13, 2, "d5", 2.62, .37),
    (15, .5, "g4", 1.30, .32), (15, 2.25, "e4", 1.18, .31),
    (16, 0, "d4", 2.38, .34),
)

# The dizi waits for the bow to release. In bars 9–10 it is the only
# sustained instrument; bar 9 ends with two empty beats on the whole score.
DIZI = (
    (2, 2.75, "a4", .76, .24), (3, 0, "g4", 1.45, .29),
    (3, 2, "e4", .97, .26),
    (6, 3.5, "e5", .45, .23), (7, 0, "d5", 1.27, .29),
    (7, 1.75, "a4", .65, .25), (7, 2.75, "g4", .88, .27),
    (9, 0, "a4", 1.65, .26), (10, 0, "g4", 1.03, .24),
    (10, 1.25, "e4", .86, .25),
    (12, 2.25, "g4", .77, .25), (12, 3.25, "a4", .53, .27),
    (14, .75, "c5", .84, .28), (14, 2, "a4", .72, .27),
    (14, 3, "g4", .84, .26),
)

# Short, rounded ruan strokes establish the tread. The second and fourth
# bar of each phrase shift the footfall; the middle two bars omit it.
RUAN = (
    ("d3", "a3"), ("g2", "d3"), ("a2", "e3"), ("d3", "a3"),
    ("d3", "a3"), ("c3", "g3"), ("g2", "d3"), ("a2", "e3"),
    None, None,
    ("d3", "a3"), ("c3", "g3"), ("g2", "d3"), ("e3", "a3"),
    ("a2", "e3"), ("d3", "a3"),
)

# The pipa alternates a snapped response with measured tremolo. Sustained
# rolls are reserved for holes in the bow or flute part.
PIPA = (
    # bar, offset, pitch, duration, tremolo
    (1, 1.00, "a3", .34, False), (1, 3.50, "d4", .28, False),
    (2, 0, "g3", .41, False), (2, 2.25, "d4", .33, False),
    (3, 1.50, "e4", .34, False), (3, 3.00, "a3", .31, False),
    (4, 1.75, "a3", .39, False),
    (5, 1.00, "e4", .31, False), (5, 3.50, "g4", .36, False),
    (6, 0, "c4", .34, False), (6, 1.5, "g3", .26, False),
    (7, 2.50, "d4", .28, False), (7, 3.75, "a3", .22, False),
    (8, 3.5, "a3", 1.28, True),
    (10, 2.15, "g3", .29, False),
    (11, 1.0, "a3", .31, False), (11, 3.5, "d4", .45, False),
    (12, 0, "g3", .34, False), (12, 1.75, "c4", .32, False),
    (13, .75, "d4", .25, False), (13, 3.50, "g4", .32, False),
    (14, 0, "e4", .54, False), (14, 1.5, "a3", .32, False),
    (15, 0, "e4", .36, False), (15, 3.5, "a3", .37, False),
    (16, 2.50, "a3", .88, True),
)


def arrange(score):
    # Slide into the answer, the quiet pickup, and the highest sustained D.
    slides = {(4, 0): -.35, (10, 2.5): -.48, (13, 2): -.55}
    for bar, offset, pitch, duration, gain in ERHU:
        score.bow((bar - 1) * 4 + offset, pitch, duration, gain, pan=.43,
                  slide=slides.get((bar, offset), 0))
    for bar, offset, pitch, duration, gain in DIZI:
        score.blow((bar - 1) * 4 + offset, pitch, duration, gain, pan=.58)
    for bar, offset, pitch, duration, tremolo in PIPA:
        score.pipa((bar - 1) * 4 + offset, pitch, duration,
                   .28 if tremolo else .31, pan=.66, tremolo=tremolo)

    for bar, dyad in enumerate(RUAN, start=1):
        if dyad is None:
            continue
        b = (bar - 1) * 4
        root, open_string = dyad
        # Let the drum skin speak before these three low ruan strokes.
        if bar in (2, 7, 8):
            score.lute(b + .125, root, .68, .42 * .89, pan=.29)
        else:
            score.lute(b, root, .68, .42, pan=.29)
        if bar == 16:
            score.strike(b, .25, True)
            continue
        score.lute(b + (1.75 if bar % 2 == 0 else 2), open_string, .43, .34, pan=.32)
        if bar in (3, 5, 7, 11, 13):
            score.lute(b + 3.25, root, .31, .27, pan=.29)

        # Low drum gives the long pulse, woodblock answers across it.
        score.strike(b, .32 if bar in (1, 5, 11, 13) else .26, True)
        block = 1.5 if bar % 2 else .75
        score.strike(b + block, .19, False)
        if bar in (2, 5, 6, 11, 13, 14):
            score.strike(b + 2.75, .22, True)
        if bar in (3, 4, 7, 12, 15):
            score.strike(b + 3.25, .15, False)
    # Bring the beat back from the spell of quiet before the second call.
    score.strike(39.25, .13, False)
    return score
