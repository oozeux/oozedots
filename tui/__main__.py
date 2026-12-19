import argparse
import os
import sys

# ── Módulo: __main__ ──

SECTIONS = {"inicio": "home", "instalar": "install", "actualizar": "update", "desinstalar": "uninstall", "registros": "logs"}


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="oozedots", description="Centro de control de OozeDots: instalar, actualizar y desinstalar.")
    parser.add_argument("section", nargs="?", default="inicio", choices=sorted(SECTIONS))
    args = parser.parse_args(argv)
    if os.geteuid() == 0:
        print("Ejecútalo como usuario normal, sin sudo.", file=sys.stderr)
        return 1
    from .app import OozeDotsApp
    OozeDotsApp(SECTIONS[args.section]).run()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
