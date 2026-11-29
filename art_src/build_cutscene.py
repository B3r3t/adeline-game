"""The film that opens Mission 5: the foal's run in the meadow, and the goblins' net.

    python3 build_cutscene.py SHOTS ../video

SHOTS is a folder holding the five animated shots of each season (v1..v5.mp4 for summer,
x1..x5.mp4 for the snowy one shown at Christmas) and Adeline's four lines (cut1..cut4.mp3).
They were made in Higgsfield from painted first frames and are too big to keep in the
project; the finished films are what is kept: video/capture.ogv and video/capture_x.ogv,
in the Ogg Theora form the game engine plays, and an .mp4 of each beside the shots.

Each shot is brought to the game's own size and joined to the next with a plain cut. The
sound is put together here from the game's own music, voices and effects, so the film
sounds like the rest of the game.
"""
import os
import subprocess
import sys

import numpy as np

SR = 44100
SIZE = "1280:720"
FPS = 25
# how long each shot is kept, in seconds
KEEP = [5.2, 5.2, 4.8, 5.2, 5.2]
HERE = os.path.dirname(os.path.abspath(__file__))


def run(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *args], check=True)


def sound(path, filters=None):
    """A recording as numbers, one channel."""
    cmd = ["ffmpeg", "-v", "error", "-i", path]
    if filters:
        cmd += ["-af", filters]
    cmd += ["-f", "f32le", "-ac", "1", "-ar", str(SR), "-"]
    return np.frombuffer(subprocess.run(cmd, check=True, capture_output=True).stdout, dtype=np.float32).copy()


def level(x, db):
    rms = np.sqrt(np.mean(x * x)) + 1e-9
    return x * (10 ** (db / 20.0) / rms)


def fade(x, rise, fall):
    x = x.copy()
    a, b = int(rise * SR), int(fall * SR)
    if a:
        x[:a] *= np.linspace(0.0, 1.0, a)
    if b:
        x[-b:] *= np.linspace(1.0, 0.0, b)
    return x


def lay(track, x, at):
    i = int(at * SR)
    x = x[: max(0, len(track) - i)]
    track[i : i + len(x)] += x


def film(shots, season, out):
    starts = np.concatenate([[0.0], np.cumsum(KEEP)])
    total = float(starts[-1])
    scenes = []
    for i, keep in enumerate(KEEP):
        look = "scale=%s:flags=lanczos,fps=%d,format=yuv420p" % (SIZE, FPS)
        if i == 0:
            look += ",fade=t=in:st=0:d=0.5"
        if i == len(KEEP) - 1:
            look += ",fade=t=out:st=%.2f:d=0.7" % (keep - 0.7)
        scene = os.path.join(shots, "scene_%s%d.mp4" % (season, i + 1))
        run("-i", os.path.join(shots, "%s%d.mp4" % (season, i + 1)), "-t", str(keep), "-an", "-vf", look,
            "-c:v", "libx264", "-crf", "17", "-preset", "medium", "-pix_fmt", "yuv420p", scene + ".tmp.mp4")
        os.replace(scene + ".tmp.mp4", scene)
        scenes.append(scene)
    listing = os.path.join(shots, "scenes_%s.txt" % season)
    with open(listing, "w") as f:
        f.write("".join("file '%s'\n" % s for s in scenes))
    silent = os.path.join(shots, "silent_%s.mp4" % season)
    run("-f", "concat", "-safe", "0", "-i", listing, "-c", "copy", silent)

    # --- the sound ---
    voice = os.path.join(HERE, "voice")
    game = os.path.join(HERE, "..", "audio")
    track = np.zeros(int(total * SR) + SR // 2, dtype=np.float32)
    merry = "x_play.mp3" if season == "x" else "play.mp3"
    tune = level(sound(os.path.join(HERE, "music", merry))[: int((starts[2] + 0.7) * SR)], -23.0)
    lay(track, fade(tune, 0.4, 1.3), 0.0)
    creep = sound(os.path.join(HERE, "music", "sneak.mp3"))[: int((total - starts[2] + 0.2) * SR)]
    lay(track, fade(level(creep, -21.0), 0.9, 1.2), starts[2] - 0.2)
    # Adeline
    for name, at in [("cut1", starts[0] + 0.5), ("cut2", starts[1] + 2.4), ("cut3", starts[2] + 1.3), ("cut4", starts[4] + 1.0)]:
        lay(track, level(sound(os.path.join(shots, name + ".mp3")), -16.0), at)
    # hooves: four quick beats and a breath, as a gallop goes
    clops = [sound(os.path.join(game, "clop_%d.ogg" % i)) for i in range(6)]
    dice = np.random.default_rng(5)
    for begin, end, loud in [(starts[0] + 1.6, starts[0] + 5.0, -27.0), (starts[1] + 0.1, starts[1] + 1.2, -24.0), (starts[1] + 2.0, starts[1] + 5.0, -26.0)]:
        t = begin
        while t < end:
            for beat in range(4):
                lay(track, level(clops[dice.integers(6)], loud + dice.uniform(-2.0, 1.0)), t + beat * 0.085)
            t += 0.5
    lay(track, level(sound(os.path.join(game, "land.ogg")), -19.0), starts[1] + 1.5)
    lay(track, level(sound(os.path.join(voice, "fx_foal.mp3")), -20.0), starts[0] + 2.4)
    lay(track, level(sound(os.path.join(voice, "whinny_a.mp3")), -19.0), starts[1] + 3.4)
    # the goblins: the game's own goblin voice, pitched up as it is there
    small = "asetrate=%d,aresample=%d" % (int(SR * 1.32), SR)
    lay(track, level(sound(os.path.join(voice, "g_nyeh.mp3"), small), -19.0), starts[3] + 0.1)
    lay(track, level(sound(os.path.join(game, "whoosh.ogg")), -17.0), starts[3] + 0.5)
    lay(track, level(sound(os.path.join(voice, "whinny_b.mp3")), -17.0), starts[3] + 1.0)
    lay(track, level(sound(os.path.join(voice, "g_taunt.mp3"), small), -18.0), starts[3] + 2.9)
    lay(track, level(sound(os.path.join(voice, "g_taunt.mp3"), small), -20.0), starts[4] + 0.1)
    lay(track, level(sound(os.path.join(game, "fx_creak.ogg")), -22.0), starts[4] + 0.6)
    lay(track, level(sound(os.path.join(voice, "fx_foal.mp3")), -21.0), starts[4] + 2.9)
    track = np.tanh(track[: int(total * SR)] * 1.1) * 0.9  # gently held under full scale
    raw = os.path.join(shots, "sound_%s.f32" % season)
    track.astype(np.float32).tofile(raw)
    name = "capture_x" if season == "x" else "capture"
    heard = ["-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", raw]
    run("-i", silent, *heard, "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "128k", os.path.join(shots, name + ".mp4"))
    run("-i", silent, *heard, "-map", "0:v", "-map", "1:a", "-c:v", "libtheora", "-q:v", "3", "-g", "50",
        "-c:a", "libvorbis", "-q:a", "4", "-ac", "2", os.path.join(out, name + ".ogv"))
    print(name, "%.1f s" % total, "%.1f MB" % (os.path.getsize(os.path.join(out, name + ".ogv")) / 1e6))


if __name__ == "__main__":
    shots, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    for season in ["v", "x"]:
        film(shots, season, out)
