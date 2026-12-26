import random
import sys

random.seed(7)
levels, services = ["INFO", "DEBUG", "WARN", "ERROR"], ["auth", "api", "web", "db"]
rows = []
for k in range(20_000):
    stamp = f"2026-12-{k % 28 + 1:02}T{k % 24:02}:{k % 60:02}:{k * 7 % 60:02}.{k % 1000:03}Z"
    rows.append(f'{stamp} {random.choice(levels)} service={random.choice(services)} id={random.randrange(10**9)} msg="{"x" * random.randrange(5, 110)}" // {{"k": {k}}}\n')
block = "".join(rows).encode()
size = int(sys.argv[2]) if len(sys.argv) > 2 else 1 << 30
with open(sys.argv[1], "wb") as out:
    for _ in range(size // len(block) + 1):
        out.write(block)
