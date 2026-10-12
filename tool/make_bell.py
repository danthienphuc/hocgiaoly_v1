#!/usr/bin/env python3
"""Tạo tiếng chuông nhà thờ NGUYÊN BẢN bằng tổng hợp âm (#86 Chuông Kinh Truyền Tin).

Không dùng bất kỳ bản thu nào: âm thanh được dựng hoàn toàn từ các họa âm của chuông đồng
(hum, prime, tierce, quint, nominal…), mỗi họa âm tắt dần theo hàm mũ với tốc độ riêng,
có "phách" nhẹ (hai tần số rất gần nhau) và một tiếng gõ ngắn lúc đánh chuông.

Kết quả: WAV PCM 16-bit, mono, 22050 Hz, khoảng 4 giây.
Ghi ra: assets/audio/bell.wav và android/app/src/main/res/raw/bell.wav (dùng cho âm báo thông báo).

Chạy:  python3 tool/make_bell.py
Chỉ dùng thư viện chuẩn của Python; kết quả luôn giống nhau (seed cố định).
"""
import math
import os
import random
import struct
import wave

RATE = 22050
SECONDS = 4.2
PRIME = 293.66  # Rê 4 — giọng chuông vừa, không chói tai trẻ nhỏ.

# (tỉ lệ tần số so với prime, biên độ, thời gian tắt dần τ giây) — tỉ lệ kiểu chuông nhà thờ phương Tây.
PARTIALS = [
    (0.50, 0.30, 3.6),   # hum
    (1.00, 0.42, 2.4),   # prime
    (1.19, 0.38, 2.0),   # tierce (quãng ba thứ — "màu" chuông)
    (1.50, 0.18, 1.5),   # quint
    (2.00, 0.55, 1.4),   # nominal
    (2.51, 0.20, 0.9),   # superquint
    (2.66, 0.16, 0.8),
    (3.01, 0.12, 0.6),
    (4.00, 0.10, 0.45),
    (5.34, 0.06, 0.3),
]
BEAT_HZ = 0.7  # phách nhẹ giữa hai nửa của mỗi họa âm


def synth():
    rnd = random.Random(86)
    n = int(RATE * SECONDS)
    out = [0.0] * n
    phases = [(rnd.random() * 2 * math.pi, rnd.random() * 2 * math.pi) for _ in PARTIALS]
    for (ratio, amp, tau), (p1, p2) in zip(PARTIALS, phases):
        f = PRIME * ratio
        w1 = 2 * math.pi * (f - BEAT_HZ / 2) / RATE
        w2 = 2 * math.pi * (f + BEAT_HZ / 2) / RATE
        k = 1.0 / (tau * RATE)
        for i in range(n):
            env = math.exp(-i * k)
            if env < 1e-4:
                break
            out[i] += amp * env * 0.5 * (math.sin(w1 * i + p1) + math.sin(w2 * i + p2))
    # Tiếng gõ: nhiễu ngắn đã lọc thông thấp đơn giản, tắt trong ~25 ms.
    lp = 0.0
    for i in range(int(RATE * 0.08)):
        lp += 0.35 * ((rnd.random() * 2 - 1) - lp)
        out[i] += 0.5 * lp * math.exp(-i / (RATE * 0.025))
    # Tấn công 3 ms (tránh tiếng "tách"), tắt dần 250 ms cuối.
    attack = int(RATE * 0.003)
    for i in range(attack):
        out[i] *= i / attack
    fade = int(RATE * 0.25)
    for i in range(fade):
        out[n - 1 - i] *= i / fade
    peak = max(abs(x) for x in out) or 1.0
    gain = 0.89 / peak  # ≈ −1 dBFS
    return [max(-1.0, min(1.0, x * gain)) for x in out]


def write(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(s * 32767)) for s in samples))
    print(f'{path}: {len(samples) / RATE:.1f}s, {os.path.getsize(path) // 1024} KB')


if __name__ == '__main__':
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    data = synth()
    write(os.path.join(root, 'assets', 'audio', 'bell.wav'), data)
    write(os.path.join(root, 'android', 'app', 'src', 'main', 'res', 'raw', 'bell.wav'), data)
