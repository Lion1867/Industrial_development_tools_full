import signal

allocate_memory = False


def start_memory_test(_signum, _frame):
    global allocate_memory
    allocate_memory = True


signal.signal(signal.SIGUSR1, start_memory_test)
print("CPU load started. Send SIGUSR1 to start the memory test.", flush=True)

while not allocate_memory:
    pass

print("Allocating memory in 8 MiB blocks.", flush=True)
blocks = []
while True:
    block = bytearray(8 * 1024 * 1024)
    for offset in range(0, len(block), 4096):
        block[offset] = 1
    blocks.append(block)
    print(f"Allocated {len(blocks) * 8} MiB in Python blocks.", flush=True)
