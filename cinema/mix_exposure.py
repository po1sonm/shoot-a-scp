"""Edit the original Sound take into the local exposure cue bank. Run with numpy."""
from pathlib import Path
import wave
import numpy as np

root = Path(__file__).parent
rate = 32000


def load(name):
    with wave.open(str(root / name)) as f:
        assert f.getsampwidth() == 2
        a = np.frombuffer(f.readframes(f.getnframes()), '<i2')
        return a.reshape(-1, f.getnchannels()).mean(axis=1), f.getframerate()


source = load('ExposureSource.wav')
old = load('Stage1.wav')
bank = np.zeros(23 * rate)


def trim(a, b, d, src=source):
    samples, sr = src
    n = round(rate * d)
    # Resample with short windowed-sinc anti-aliasing for downward shifts.
    step = (b-a)*sr/n
    cutoff = min(.94, .94/abs(step))
    u = a*sr + np.arange(n)*step
    result = np.zeros(n)
    for k in range(-18, 19):
        ix = np.floor(u).astype(int) + k
        x = ix-u
        result += samples[np.clip(ix, 0, len(samples)-1)] * np.sinc(x*cutoff)*cutoff*(.5+.5*np.cos(x*np.pi/19))
    return result / max(1, abs(result).max())


def put(offset, length, *clips):
    mix = np.zeros(round(length*rate))
    for delay, gain, sound in clips:
        i = round(delay*rate)
        clip = sound[:len(mix)-i].copy()
        head, tail = min(80,len(clip)//4), min(1900,len(clip)//3)
        clip[:head] *= np.linspace(0, 1, head)
        clip[-tail:] *= np.linspace(1, 0, tail)**2
        mix[i:i+len(clip)] += gain*clip
    i = round(offset*rate)
    bank[i:i+len(mix)] = .83*mix / abs(mix).max()


def accent(hz, stop, d):
    t = np.arange(round(d*rate))/rate
    return np.sin(2*np.pi*(stop*t+(hz-stop)*.07*(1-np.exp(-t/.07))))*np.exp(-5*t/d)


put(.10,.71, (0,.67,trim(0,.32,.71,old)),(.11,.47,trim(.29,.73,.34)))
put(1,.17,(0,1,trim(.867,1.10,.17)))
put(1.3,.36,(0,.92,trim(1,1.34,.36,old)),(.017,.5,trim(2.59,2.95,.33)))
put(2,.99,(0,1,trim(1.33,2.06,.91)),(.28,.65,trim(2,2.54,.71,old)))
put(3.2,.15,(0,1,trim(8.634,8.85,.15)))
put(3.6,.53,(0,.56,trim(4.29,5.69,.53)),(0,.72,trim(7.021,6.42,.53)))
put(4.3,1.16,(0,.94,trim(5.47,7.028,1.16)),(0,.22,trim(4,4.41,1.13,old)),(0,.2,accent(224,90,.52)))
put(5.6,1.05,(0,1,trim(7.038,8.3,1.05)),(0,.62,accent(160,47,.65)),(.022,.35,trim(5,5.65,.67,old)),(.096,.26,trim(8.63,9.25,.61)))
put(6.9,.76,(0,1,trim(10.21,10.87,.76)),(.12,.26,trim(5.64,4.33,.63)))
put(7.9,.38,(0,.87,trim(7,7.46,.38,old)),(.01,.7,trim(8.635,8.89,.25)),(.008,.53,accent(118,56,.21)))
put(8.5,.075,(0,.9,trim(11.401,11.52,.075)))
put(9,.74,(0,1,trim(13.13,14,.74)),(0,.3,accent(226,82,.31)),(.064,.31,trim(11.57,11.36,.18)),(.132,.17,trim(8.634,8.85,.13)),(.09,.16,trim(13.13,13.43,.34)))
put(10,.89,(0,.87,trim(14.86,15.92,.89)),(.02,.5,accent(201,68,.49)),(.034,.32,trim(7.03,5.88,.41)),(.196,.24,trim(15.05,15.77,.52)),(.096,.23,trim(13.71,13.16,.41)),(.299,.17,trim(13.13,13.49,.31)))
put(11.1,.42,(0,.83,trim(16.264,16.66,.42)),(.027,.37,trim(16.41,16.52,.092)))
put(11.7,.8,(0,1,trim(17.31,18.16,.8)),(0,.44,accent(127,62,.37)),(.025,.35,trim(16.266,16.56,.36)),(.087,.16,trim(16.26,16.52,.3)))
put(12.7,.91,(0,.87,trim(18.47,20.33,.91)),(.28,.28,trim(16.82,16.26,.55)))
put(13.8,1.24,(0,1,trim(20.414,21.32,1.24)),(0,.55,accent(144,51,.74)),(.084,.27,trim(16.82,17.22,.84)),(.112,.25,trim(13.13,13.97,.59)))
put(15.3,1.93,(0,.8,trim(21.33,23.41,1.93)),(0,.33,trim(25.57,23.75,1.93)),(.90,.39,trim(8.13,7.027,.728)))
put(17.5,2.45,(0,.91,trim(23.427,26.64,2.45)),(0,.51,accent(143,39,1.2)),(.027,.27,trim(16.264,17.1,1.46)),(.201,.14,trim(23.427,26.24,2.1)),(.044,.27,accent(248,44,.81)),(.215,.15,trim(10.82,10.19,.66)))
put(20.2,1.7,(0,1,trim(21.44,22.55,1.7)))
put(22,.69,(0,.74,trim(18.36,19.36,.69)),(.07,.55,trim(11.92,12.41,.4)))
with wave.open(str(root/'Exposure.wav'),'wb') as f:
    f.setparams((1,2,rate,0,'NONE','not compressed'))
    f.writeframes(np.rint(bank*32767).astype('<i2').tobytes())
