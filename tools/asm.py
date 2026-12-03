#!/usr/bin/env python3
"""Tiny RV32I assembler for the course project.

Usage:  python3 tools/asm.py asm/task2_fib.s -o mem/task2_fib.mem [-l mem/task2_fib.lst] [-D NAME=VALUE ...]

Supported:  add sub sll srl and or xor | addi ori | lw sw | beq bne blt bge | jal jalr | lui
Pseudo:     nop, mv, li (12-bit), j, jr, ret, call, beqz, bnez
Directives: .equ NAME, value      (values may also be passed with -D)
Output:     one instruction per line, 4 little-endian hex bytes, loadable with $readmemh.
"""
import re, sys, argparse

REGS = {f"x{i}": i for i in range(32)}
REGS.update({"zero": 0, "ra": 1, "sp": 2, "gp": 3, "tp": 4, "t0": 5, "t1": 6, "t2": 7,
             "s0": 8, "fp": 8, "s1": 9})
REGS.update({f"a{i}": 10 + i for i in range(8)})
REGS.update({f"s{i}": 16 + i for i in range(2, 12)})
REGS.update({f"t{i}": 28 + i - 3 for i in range(3, 7)})

R_TYPE = {"add": (0, 0x00), "sub": (0, 0x20), "sll": (1, 0), "srl": (5, 0),
          "xor": (4, 0), "or": (6, 0), "and": (7, 0)}
I_ARITH = {"addi": 0, "ori": 6}
BRANCH = {"beq": 0, "bne": 1, "blt": 4, "bge": 5}


def reg(tok):
    t = tok.strip()
    if t not in REGS:
        raise ValueError(f"unknown register '{tok}'")
    return REGS[t]


def num(tok, syms):
    t = tok.strip()
    if t in syms:
        return syms[t]
    return int(t, 0)


def sx_check(v, bits, what):
    lo, hi = -(1 << (bits - 1)), (1 << (bits - 1)) - 1
    if not lo <= v <= hi:
        raise ValueError(f"{what} {v} out of {bits}-bit signed range")


def enc_r(f7, rs2, rs1, f3, rd, op): return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op
def enc_i(imm, rs1, f3, rd, op): return ((imm & 0xFFF) << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op
def enc_s(imm, rs2, rs1, f3, op): return (((imm >> 5) & 0x7F) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((imm & 0x1F) << 7) | op
def enc_b(imm, rs2, rs1, f3, op):
    return (((imm >> 12) & 1) << 31) | (((imm >> 5) & 0x3F) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (((imm >> 1) & 0xF) << 8) | (((imm >> 11) & 1) << 7) | op
def enc_u(imm20, rd, op): return ((imm20 & 0xFFFFF) << 12) | (rd << 7) | op
def enc_j(imm, rd, op):
    return (((imm >> 20) & 1) << 31) | (((imm >> 1) & 0x3FF) << 21) | (((imm >> 11) & 1) << 20) | (((imm >> 12) & 0xFF) << 12) | (rd << 7) | op


def parse_mem(tok, syms):
    m = re.fullmatch(r"\s*(.*?)\s*\(\s*(\w+)\s*\)\s*", tok)
    if not m:
        raise ValueError(f"bad memory operand '{tok}'")
    off = num(m.group(1), syms) if m.group(1) else 0
    return off, reg(m.group(2))


def assemble(lines, defines):
    syms = dict(defines)
    items = []          # (pc, mnemonic, operands, source line)
    labels = {}
    pc = 0
    for raw in lines:
        line = re.split(r"#|//", raw)[0].strip()
        if not line:
            continue
        m = re.match(r"\.equ\s+(\w+)\s*,\s*(\S+)", line)
        if m:
            syms.setdefault(m.group(1), int(m.group(2), 0))     # -D overrides .equ
            continue
        while True:
            m = re.match(r"(\w+):\s*(.*)", line)
            if not m:
                break
            labels[m.group(1)] = pc
            line = m.group(2).strip()
        if not line:
            continue
        parts = line.split(None, 1)
        mn = parts[0].lower()
        ops = [o.strip() for o in re.split(r",(?![^(]*\))", parts[1])] if len(parts) > 1 else []
        items.append((pc, mn, ops, raw.rstrip()))
        pc += 4
    syms.update(labels)

    words = []
    for pc, mn, ops, src in items:
        try:
            words.append((pc, encode(pc, mn, ops, syms, labels), src))
        except Exception as e:
            raise SystemExit(f"error at 0x{pc:03x}: '{src.strip()}': {e}")
    return words, labels


def encode(pc, mn, ops, syms, labels):
    # pseudo instructions
    if mn == "nop":  return enc_i(0, 0, 0, 0, 0x13)
    if mn == "mv":   return enc_i(0, reg(ops[1]), 0, reg(ops[0]), 0x13)
    if mn == "li":
        v = num(ops[1], syms); sx_check(v, 12, "li immediate (use lui+ori)")
        return enc_i(v, 0, 0, reg(ops[0]), 0x13)
    if mn == "j":    return enc_j(labels[ops[0]] - pc, 0, 0x6F)
    if mn == "call": return enc_j(labels[ops[0]] - pc, 1, 0x6F)
    if mn == "jr":   return enc_i(0, reg(ops[0]), 0, 0, 0x67)
    if mn == "ret":  return enc_i(0, 1, 0, 0, 0x67)
    if mn == "beqz": return enc_b(labels[ops[1]] - pc, 0, reg(ops[0]), 0, 0x63)
    if mn == "bnez": return enc_b(labels[ops[1]] - pc, 0, reg(ops[0]), 1, 0x63)

    if mn in R_TYPE:
        f3, f7 = R_TYPE[mn]
        return enc_r(f7, reg(ops[2]), reg(ops[1]), f3, reg(ops[0]), 0x33)
    if mn in I_ARITH:
        v = num(ops[2], syms); sx_check(v, 12, "immediate")
        return enc_i(v, reg(ops[1]), I_ARITH[mn], reg(ops[0]), 0x13)
    if mn == "lw":
        off, rs1 = parse_mem(ops[1], syms); sx_check(off, 12, "offset")
        return enc_i(off, rs1, 2, reg(ops[0]), 0x03)
    if mn == "sw":
        off, rs1 = parse_mem(ops[1], syms); sx_check(off, 12, "offset")
        return enc_s(off, reg(ops[0]), rs1, 2, 0x23)
    if mn in BRANCH:
        off = labels[ops[2]] - pc; sx_check(off, 13, "branch offset")
        return enc_b(off, reg(ops[1]), reg(ops[0]), BRANCH[mn], 0x63)
    if mn == "jal":
        if len(ops) == 1: rd, tgt = 1, ops[0]
        else:             rd, tgt = reg(ops[0]), ops[1]
        off = labels[tgt] - pc; sx_check(off, 21, "jal offset")
        return enc_j(off, rd, 0x6F)
    if mn == "jalr":
        off, rs1 = parse_mem(ops[1], syms); sx_check(off, 12, "offset")
        return enc_i(off, rs1, 0, reg(ops[0]), 0x67)
    if mn == "lui":
        v = num(ops[1], syms)
        if not 0 <= v < (1 << 20): raise ValueError("lui immediate must be 0..0xFFFFF")
        return enc_u(v, reg(ops[0]), 0x37)
    raise ValueError(f"unsupported instruction '{mn}'")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src"); ap.add_argument("-o", required=True); ap.add_argument("-l")
    ap.add_argument("-D", action="append", default=[])
    ap.add_argument("--title", default="")
    ap.add_argument("--size", type=int, default=1024, help="instruction memory size in bytes (default 1024)")
    ap.add_argument("--labels", help="write label addresses as a Verilog include (localparam L_<name>)")
    a = ap.parse_args()
    defs = {}
    for d in a.D:
        k, v = d.split("="); defs[k] = int(v, 0)
    words, labels = assemble(open(a.src).read().splitlines(), defs)
    inv = {}
    for k, v in labels.items(): inv.setdefault(v, []).append(k)
    with open(a.o, "w") as f:
        f.write(f"// {a.title or a.src}  ({len(words)} instructions) - generated by tools/asm.py\n")
        f.write("// 4 bytes per instruction, little-endian (lowest byte first), hex; loaded with $readmemh\n")
        for pc, w, src in words:
            b = [(w >> (8 * i)) & 0xFF for i in range(4)]
            lab = ("<" + ",".join(inv[pc]) + "> ") if pc in inv else ""
            f.write(f"{b[0]:02X} {b[1]:02X} {b[2]:02X} {b[3]:02X} // 0x{pc:03X} {lab}{re.split('#|//', src)[0].strip()}\n")
        for pc in range(len(words) * 4, a.size, 4):       # pad to the full instruction-memory size (no readmemh warning)
            f.write("00 00 00 00 // unused\n")
    if a.l:
        with open(a.l, "w") as f:
            for pc, w, src in words:
                lab = (",".join(inv[pc]) + ":") if pc in inv else ""
                f.write(f"{pc:04X}  {w:08X}  {lab:14s} {re.split('#|//', src)[0].strip()}\n")
    if a.labels:
        with open(a.labels, "w") as f:
            for k, v in sorted(labels.items(), key=lambda kv: kv[1]):
                f.write(f"localparam [31:0] L_{k} = 32'h{v:08X};\n")
    print(f"{a.src}: {len(words)} instructions, {len(labels)} labels -> {a.o}")


if __name__ == "__main__":
    main()
