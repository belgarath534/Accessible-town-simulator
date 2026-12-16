"""Makes the game's sound effects from scratch (no outside recordings).
Run: python3 tools/make_audio.py  (needs numpy and ffmpeg). Writes TownSimulator/Resources/Sounds/.
The game's music is Kevin MacLeod's (see CREDITS.md); `python3 tools/make_audio.py music` still makes
the old home-made placeholder songs, and would overwrite those files."""
import numpy as np, subprocess, os, sys, wave

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "TownSimulator", "Resources", "Sounds")
rng = np.random.default_rng(7)

def hz(n): return 440.0 * 2 ** ((n - 69) / 12)
def t_of(sec): return np.arange(int(sec * SR)) / SR

def env(n, a=0.01, d=0.3, s=0.0, r=0.05, length=None):
    a_n, r_n = max(1, int(a * SR)), max(1, int(r * SR))
    e = np.ones(n)
    e[:a_n] = np.linspace(0, 1, a_n)
    rest = n - a_n
    if rest > 0:
        e[a_n:] = s + (1 - s) * np.exp(-np.arange(rest) / (d * SR))
    e[-r_n:] *= np.linspace(1, 0, r_n)
    return e

def sine(f, sec, **k): t = t_of(sec); return np.sin(2*np.pi*f*t) * env(len(t), **k)
def pluck(f, sec, bright=0.5):
    n = int(sec * SR); p = max(2, int(SR / f))
    buf = rng.uniform(-1, 1, p); out = np.empty(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = (buf[i % p] + buf[(i + 1) % p]) * 0.5 * (0.993 + 0.006 * bright)
    return out * env(n, a=0.002, d=sec, r=0.05)
def epiano(f, sec):
    t = t_of(sec); tone = np.sin(2*np.pi*f*t + 0.8*np.sin(2*np.pi*f*2*t) * np.exp(-t*3))
    return tone * env(len(t), a=0.005, d=0.9, s=0.1, r=0.1) * (1 + 0.15*np.sin(2*np.pi*5*t))
def bell(f, sec):
    t = t_of(sec); return (np.sin(2*np.pi*f*t) + 0.4*np.sin(2*np.pi*f*2.76*t)*np.exp(-t*4) + 0.2*np.sin(2*np.pi*f*5.4*t)*np.exp(-t*8)) * env(len(t), a=0.002, d=0.8, r=0.1)
def marimba(f, sec):
    t = t_of(sec); return (np.sin(2*np.pi*f*t) + 0.3*np.sin(2*np.pi*f*4*t)*np.exp(-t*20)) * env(len(t), a=0.002, d=0.25, r=0.05)
def flute(f, sec):
    t = t_of(sec); vib = 1 + 0.004*np.sin(2*np.pi*5.5*t)
    x = np.sin(2*np.pi*f*vib*t) + 0.15*np.sin(2*np.pi*2*f*t) + 0.02*rng.standard_normal(len(t))
    return x * env(len(t), a=0.08, d=2, s=0.8, r=0.15)
def pad(freqs, sec, bright=0.3):
    t = t_of(sec); x = np.zeros(len(t))
    for f in freqs:
        for det in (-0.4, 0.4):
            ph = 2*np.pi*(f+det)*t
            x += np.sin(ph) + bright*np.sin(2*ph)/2 + bright*0.5*np.sin(3*ph)/3
    return x / (len(freqs)*2) * env(len(t), a=sec*0.35, d=10, s=1, r=sec*0.35)
def kick(): t = t_of(0.35); return np.sin(2*np.pi*(50 + 90*np.exp(-t*30))*t) * np.exp(-t*9)
def snare(): t = t_of(0.2); return (0.6*rng.standard_normal(len(t)) + 0.4*np.sin(2*np.pi*190*t)) * np.exp(-t*22)
def hat(): t = t_of(0.06); n = rng.standard_normal(len(t)); n = np.diff(n, prepend=0); return n * np.exp(-t*70) * 0.5
def noise_swell(sec):
    n = rng.standard_normal(int(sec*SR)); k = 400; n = np.convolve(n, np.ones(k)/k, mode='same') * 8
    return n * env(len(n), a=sec*0.5, d=10, s=1, r=sec*0.5)

class Track:
    def __init__(self, sec): self.l = np.zeros(int(sec*SR)+SR*3); self.r = self.l.copy(); self.sec = sec
    def add(self, x, at, gain=1.0, pan=0.0):
        i = int(at*SR); x = x[:len(self.l)-i]
        self.l[i:i+len(x)] += x*gain*(1-pan)/1; self.r[i:i+len(x)] += x*gain*(1+pan)/1
    def echo(self, delay, fb, mix):
        d = int(delay*SR)
        for ch in (self.l, self.r):
            wet = ch.copy()
            for k in range(1, 5): wet[d*k:] += ch[:-d*k] * (fb**k)
            ch[:] = ch*(1-mix) + wet*mix
    def loop_ready(self):
        n = int(self.sec*SR); tail_l, tail_r = self.l[n:], self.r[n:]
        L, R = self.l[:n].copy(), self.r[:n].copy()
        L[:len(tail_l)] += tail_l; R[:len(tail_r)] += tail_r   # wrap the ringing tail to the start, so the loop is seamless
        peak = max(np.abs(L).max(), np.abs(R).max()) or 1
        return np.stack([L, R], 1) / peak * 0.8

CH = {  # chord roots and qualities as MIDI note lists
    'C': [48, 55, 60, 64, 67], 'G': [43, 55, 59, 62, 67], 'Am': [45, 57, 60, 64, 69], 'F': [41, 57, 60, 65, 69],
    'Em': [40, 55, 59, 64, 67], 'D': [38, 54, 57, 62, 66], 'Dm': [38, 53, 57, 62, 65], 'Bb': [46, 53, 58, 62, 65],
    'Fmaj7': [41, 57, 60, 64, 69], 'Em7': [40, 55, 59, 62, 67], 'Dm7': [38, 53, 57, 60, 65], 'Cmaj7': [36, 52, 55, 59, 64],
    'Amadd9': [45, 57, 59, 60, 64], 'Fadd9': [41, 55, 57, 60, 65], 'Cadd9': [48, 55, 62, 64, 67], 'G6': [43, 55, 59, 64, 67],
}

def song(name, bpm, prog, bars_per_chord, reps, voice):
    beat = 60/bpm; bar = beat*4; total = len(prog)*bars_per_chord*bar*reps
    tr = Track(total); scale_cache = {}
    t = 0.0; idx = 0
    for rep in range(reps):
        for ci, c in enumerate(prog):
            notes = CH[c]; dur = bars_per_chord*bar
            voice(tr, notes, t, dur, beat, rep, ci)
            t += dur; idx += 1
    return tr

def v_menu(tr, n, t, dur, beat, rep, ci):
    tr.add(pad([hz(x) for x in n[1:4]], dur+1, 0.2), t, 0.25)
    pattern = [n[1], n[2], n[3], n[4], n[3], n[2], n[3]+12, n[2]]
    for i in range(int(dur/(beat/2))):
        tr.add(epiano(hz(pattern[i % 8]), 1.2), t+i*beat/2, 0.22, pan=(-0.3 if i % 2 else 0.3))
    tr.add(sine(hz(n[0]), dur, a=0.02, d=1.5, s=0.3, r=0.2), t, 0.3)

def v_farm(tr, n, t, dur, beat, rep, ci):
    strum = [n[0], n[2], n[3], n[4], n[3]+12, n[4], n[3], n[2]]
    for i in range(int(dur/(beat/2))):
        tr.add(pluck(hz(strum[i % 8]), 1.0, 0.6), t+i*beat/2, 0.35 if i % 4 == 0 else 0.22, pan=-0.25)
    for b in range(int(dur/beat)):
        tr.add(sine(hz(n[0]-12+12), 0.5, a=0.005, d=0.25, r=0.05), t+b*beat, 0.35 if b % 2 == 0 else 0.0)
    if rep % 2 == 1:   # a simple flute tune on the second pass
        mel = [n[4]+12, n[3]+12, n[2]+12, n[3]+12]
        for i, m in enumerate(mel):
            tr.add(flute(hz(m), beat*1.9), t+i*beat*2, 0.16, pan=0.3)

def v_space(tr, n, t, dur, beat, rep, ci):
    tr.add(pad([hz(x) for x in n[:4]] + [hz(n[1]+12)], dur+2, 0.5), t, 0.4)
    arp = [n[1]+12, n[2]+12, n[3]+12, n[4]+12, n[3]+24, n[4]+12]
    for i in range(int(dur/(beat/2))):
        if (i*7 + ci) % 3 != 2:
            tr.add(bell(hz(arp[(i*5) % 6]), 1.5), t+i*beat/2, 0.11, pan=np.sin(i)*0.6)

def v_city(tr, n, t, dur, beat, rep, ci):
    for b in range(int(dur/beat)):
        at = t+b*beat
        tr.add(kick(), at, 0.5 if b % 2 == 0 else 0.0)
        if b % 2 == 1: tr.add(snare(), at, 0.18)
        tr.add(hat(), at+beat/2*1.08, 0.2); tr.add(hat(), at, 0.12)
    for hit in (0, 1.5, 2.5) if ci % 2 == 0 else (0, 2, 3.5):
        for x in n[1:]:
            tr.add(epiano(hz(x), beat*1.6), t+hit*beat, 0.09)
    for b in range(int(dur/beat)):
        tr.add(sine(hz(n[0]-12+12), beat*0.9, a=0.01, d=0.5, s=0.4, r=0.05), t+b*beat, 0.33 if b % 4 in (0, 3) else 0)
    if rep >= 1:
        mel = [n[4]+12, n[3]+12, n[4]+12, n[2]+12]
        for i, m in enumerate(mel):
            tr.add(epiano(hz(m), beat*1.5), t+i*beat+beat*0.5, 0.12, pan=0.2)

def v_ocean(tr, n, t, dur, beat, rep, ci):
    tr.add(pad([hz(x) for x in n[1:]], dur+2, 0.15), t, 0.35)
    tr.add(noise_swell(dur), t, 0.06)
    pattern = [n[2], n[3], n[4], n[3]+12, n[4], n[2]+12]
    for i in range(int(dur/(beat/2))):
        if i % 3 != 1:
            tr.add(marimba(hz(pattern[i % 6]+12), 0.6), t+i*beat/2, 0.2, pan=-0.4 + 0.8*((i % 6)/5))
    for k in range(3):  # bubbles
        at = t + rng.uniform(0, dur-0.3); f0 = rng.uniform(600, 1200); tt = t_of(0.12)
        tr.add(np.sin(2*np.pi*(f0 + 3000*tt)*tt) * np.exp(-tt*30), at, 0.05, pan=rng.uniform(-0.8, 0.8))

def write(name, stereo, fmt="m4a"):
    os.makedirs(OUT, exist_ok=True)
    wav = f"/tmp/{name}.wav"
    data = (np.clip(stereo, -1, 1) * 32767).astype(np.int16)
    with wave.open(wav, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
    dest = os.path.join(OUT, f"{name}.{fmt}")
    args = ["ffmpeg", "-y", "-loglevel", "error", "-i", wav]
    args += ["-c:a", "aac", "-b:a", "112k"] if fmt == "m4a" else ["-c:a", "pcm_s16le"]
    subprocess.run(args + [dest], check=True); os.remove(wav)
    print("wrote", dest)

def music():
    songs = {
        "music-menu": (72, ['C', 'Am', 'F', 'G'], 1, 3, v_menu, 0.6),
        "music-farm": (104, ['G', 'D', 'Em', 'C'], 1, 4, v_farm, 0),
        "music-space": (66, ['Dm', 'Bb', 'F', 'C'], 1, 3, v_space, 1.0),
        "music-city": (84, ['Fmaj7', 'Em7', 'Dm7', 'Cmaj7'], 1, 4, v_city, 0),
        "music-ocean": (70, ['Amadd9', 'Fadd9', 'Cadd9', 'G6'], 1, 3, v_ocean, 0.5),
    }
    for name, (bpm, prog, bpc, reps, voice, ech) in songs.items():
        tr = song(name, bpm, prog, bpc, reps, voice)
        if ech: tr.echo(60/bpm*0.75, 0.35, 0.3*ech)
        write(name, tr.loop_ready())

def sfx():
    def mono(x, gain=0.8): x = x / (np.abs(x).max() or 1) * gain; return np.stack([x, x], 1)
    def seq(notes, step, maker, length=0.8):
        out = np.zeros(int((step*len(notes)+length)*SR))
        for i, m in enumerate(notes):
            s = maker(hz(m), length); i0 = int(i*step*SR); out[i0:i0+len(s)] += s
        return out
    knock = lambda: (lambda t: (np.sin(2*np.pi*180*t)*0.7 + 0.5*rng.standard_normal(len(t))*np.exp(-t*60)) * np.exp(-t*25))(t_of(0.15))
    build = np.zeros(int(0.7*SR))
    for i in range(3): k = knock(); build[int(i*0.18*SR):int(i*0.18*SR)+len(k)] += k
    write("sfx-build", mono(build), "wav")
    write("sfx-finish", mono(seq([72, 76, 79, 84], 0.09, bell, 1.0)), "wav")
    write("sfx-day", mono(seq([67, 72], 0.16, bell, 1.2), 0.6), "wav")
    write("sfx-error", mono((lambda t: np.sign(np.sin(2*np.pi*110*t))*0.3*np.exp(-t*6))(t_of(0.35)), 0.5), "wav")
    write("sfx-levelup", mono(seq([60, 64, 67, 72, 76, 79, 84], 0.08, epiano, 1.2)), "wav")
    write("sfx-good", mono(seq([76, 83], 0.12, bell, 0.9), 0.6), "wav")
    write("sfx-bad", mono(seq([64, 60, 57], 0.18, epiano, 0.8), 0.6), "wav")
    write("sfx-vehicle", mono((lambda t: (np.sign(np.sin(2*np.pi*330*t)) + np.sign(np.sin(2*np.pi*415*t)))*0.2*env(len(t), a=0.01, d=1, s=1, r=0.05))(np.concatenate([t_of(0.18), np.zeros(int(0.08*SR)), t_of(0.3)])), 0.45), "wav")
    write("sfx-coin", mono(seq([88, 93], 0.06, bell, 0.5), 0.5), "wav")
    win = seq([60, 64, 67, 72, 67, 72, 76, 79, 84], 0.13, epiano, 1.5)
    low = 0.5 * seq([48, 55, 60], 0.39, epiano, 2.0); n = min(len(win), len(low)); win[:n] += low[:n]
    write("sfx-win", mono(win), "wav")

if __name__ == "__main__":
    which = sys.argv[1:] or ["sfx"]
    if "sfx" in which: sfx()
    if "music" in which: music()
