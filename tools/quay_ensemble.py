"""The quay, 16 bars in 4/4 at 68 BPM.

Bars are numbered from one. Offsets and note lengths are in quarter notes.
The opening D–G–A–E passes from the zheng to the xiao. The erhu takes the
xiao's last E across bars 4–5, then hands E back to the xiao in bar 14.
"""

# Bar, offset, pitch, length, gain. The zheng leaves its upper strings alone
# while the bowed melody speaks. The low notes in those bars answer its gaps.
ZHENG = [
    (1, 0, "d4", 1.20, .39), (1, 1.50, "g4", .82, .34), (1, 2.50, "a4", 1.05, .37),
    (2, .12, "e4", 1.40, .34), (2, 3.35, "a3", .45, .23),
    (3, 1.75, "d4", .64, .24), (3, 3.55, "g3", .42, .22),
    (4, .50, "d4", .82, .25),
    (5, 1.60, "a3", .68, .24), (5, 3.55, "d4", .45, .22),
    (6, 2.35, "g3", .76, .25),
    (7, 2.65, "a3", .68, .25), (7, 3.40, "d4", .55, .29),
    (8, 0, "g4", 1.0, .31), (8, 1.60, "d4", 1.05, .30),
    (9, 1.62, "a3", .50, .23), (9, 3.52, "d4", .46, .24),
    (10, 1.45, "g3", .55, .25),
    (11, 1.50, "d5", .75, .33), (11, 2.50, "a4", .62, .30), (11, 3.32, "g4", .54, .29),
    (12, 1.92, "e4", .66, .27),
    (13, 3.56, "d4", .42, .22),
    (14, 1.75, "a3", .70, .24), (14, 3.38, "e4", .50, .23),
    (15, .08, "d5", .90, .35), (15, 1.56, "a4", .65, .31), (15, 2.54, "g4", .95, .31),
    (16, .08, "d4", 1.35, .33), (16, 1.63, "a3", .80, .23),
]

XIAO = [
    (2, 1.68, "e4", 1.38, .31),
    (3, 0, "g4", 1.18, .32), (3, 1.56, "a4", .77, .30), (3, 2.61, "c5", 1.05, .32),
    (4, 0, "a4", 1.15, .31), (4, 1.53, "g4", .64, .27), (4, 2.48, "e4", 1.32, .29),
    (7, 2.30, "a4", .64, .24), (7, 3.13, "g4", .64, .25),
    (9, .12, "a4", 1.22, .32), (9, 1.66, "c5", .68, .31), (9, 2.60, "d5", 1.10, .34),
    (10, .06, "c5", 1.13, .32), (10, 1.57, "a4", .70, .30), (10, 2.60, "g4", 1.13, .30),
    (14, .06, "e4", 1.48, .30), (14, 2.50, "g4", .85, .28),
    (15, 3.35, "e4", .46, .24),
]

# Last column is a short approach from below, in semitones. D4 is the open
# lower string. In bars 9–10 the erhu stays below the xiao's climbing phrase.
ERHU = [
    (5, .04, "e4", .86, .31, -.24), (5, 1.30, "g4", .99, .33, 0), (5, 2.76, "a4", .91, .34, -.35),
    (6, .06, "d5", 1.30, .34, -.48), (6, 1.68, "c5", .71, .31, 0), (6, 2.64, "a4", 1.06, .30, 0),
    (7, .10, "g4", 1.86, .32, -.28),
    (9, .36, "e4", 1.15, .22, 0), (9, 2.13, "d4", 1.24, .23, 0),
    (10, .20, "g4", .98, .23, 0), (10, 1.68, "d4", 1.60, .22, 0),
    (11, 0, "g4", 1.28, .29, -.34), (11, 2.10, "e4", 1.20, .25, 0),
    (13, .06, "d4", 1.18, .32, 0), (13, 1.56, "g4", .72, .32, -.30), (13, 2.57, "a4", .98, .33, 0),
    (16, .42, "d4", 1.75, .25, 0),
]

RUAN = [
    (1, .56, "d3", 1.08, .28),
    (2, 0, "a2", 1.08, .31), (2, 2.54, "e3", .61, .24),
    (3, .12, "g2", 1.28, .30), (3, 3.08, "d3", .58, .23),
    (4, .10, "a2", 1.18, .28), (4, 3.45, "c3", .38, .22),
    (5, 0, "d3", 1.16, .31), (5, 2.49, "a2", .66, .25),
    (6, .09, "c3", 1.28, .30), (6, 2.92, "g2", .55, .23),
    (7, .38, "g2", 1.22, .30),
    (8, .32, "d3", 1.25, .27),
    (9, 0, "d3", .93, .31), (9, 1.49, "a2", .55, .25), (9, 3.42, "c3", .37, .23),
    (10, .12, "c3", 1.06, .31), (10, 2.64, "g2", .73, .27),
    (11, 0, "g2", 1.20, .29), (11, 3.48, "a2", .46, .23),
    (12, .15, "g2", .92, .26), (12, 2.30, "a2", .86, .28),
    (13, .30, "d3", 1.22, .28),
    (14, .10, "a2", 1.28, .29), (14, 2.80, "e3", .64, .23),
    (15, .24, "g2", 1.22, .28), (15, 3.16, "a2", .52, .25),
    (16, 0, "d3", 1.80, .30),
]

# The sheng articulates changes of harmony. At bar 12 the two small chords
# have the middle register to themselves before the erhu picks up the theme.
SHENG = [
    (3, .35, ("g3", "d4"), 1.28, .21),
    (4, 1.28, ("a3", "e4"), 1.10, .18),
    (6, .30, ("c4", "g4"), 1.18, .20),
    (7, 2.08, ("g3", "d4"), 1.30, .19),
    (9, .78, ("a3", "d4"), 1.04, .18),
    (10, .28, ("c4", "g4"), 1.17, .20),
    (12, .22, ("g3", "d4"), 1.36, .26), (12, 2.27, ("a3", "e4"), 1.23, .25),
    (15, 1.28, ("g3", "d4"), 1.25, .19),
]


def arrange(score):
    for bar, offset, note, length, gain in ZHENG:
        score.pick((bar - 1) * 4 + offset, note, gain, pan=.35, length=length,
                   bent=(bar, offset) in ((1, 2.50), (8, 0), (11, 3.32), (15, 2.54)))
    for bar, offset, note, length, gain in XIAO:
        score.blow((bar - 1) * 4 + offset, note, length, gain, pan=.65)
    for bar, offset, note, length, gain, slide in ERHU:
        score.bow((bar - 1) * 4 + offset, note, length, gain, pan=.44, slide=slide)
    for bar, offset, note, length, gain in RUAN:
        score.lute((bar - 1) * 4 + offset, note, length, gain, pan=.27)
    for bar, offset, notes, length, gain in SHENG:
        score.reeds((bar - 1) * 4 + offset, notes, length, gain, pan=.56)
    # The taps mark two changes of phrase. No continuous drum pattern in dialogue.
    for bar, offset, gain, low in [(4, 3.54, .095, False), (9, 0, .13, True), (10, 3.50, .10, False),
                                   (12, 2.25, .11, True)]:
        score.strike((bar - 1) * 4 + offset, gain, low)
    return score
