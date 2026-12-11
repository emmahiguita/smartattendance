# ============================================================================
# ARCHIVO: katalon_driver.py
# QUÉ HACE: Driver automatizado estilo Katalon para Android vía ADB + XML
#           (`uiautomator dump`) con localización dinámica por texto/hint y
#           respaldo por coordenadas, más grabación MP4 con scrcpy.
# CÓMO FUNCIONA: Captura el árbol UI real del dispositivo, busca nodos por
#                texto/content-desc/hint, calcula su centro y ejecuta taps.
# POR QUÉ: Elimina latencia LLM y garantiza pruebas rápidas y deterministas.
# ============================================================================

import re
import signal
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path

SCRCPY = (
    r"C:\Users\emman\AppData\Local\Microsoft\WinGet\Packages"
    r"\Genymobile.scrcpy_Microsoft.Winget.Source_8wekyb3d8bbwe"
    r"\scrcpy-win64-v4.1\scrcpy.exe"
)


class KatalonDriver:
    """Driver rápido estilo Katalon (Dynamic-First + Coordinate-Fallback)."""

    def __init__(self, serial: str):
        self.serial = serial
        self._rec_proc = None
        m = re.search(r"(\d+)x(\d+)", self.shell("wm size"))
        self.w, self.h = (int(m.group(1)), int(m.group(2))) if m else (1080, 2400)

    def scale(self, x: int, y: int) -> tuple[int, int]:
        return (round(x * self.w / 1080), round(y * self.h / 2400))

    def adb(self, *args: str, timeout: int = 20) -> str:
        cmd = ["adb", "-s", self.serial, *args]
        res = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
        )
        return res.stdout.strip()

    def shell(self, cmd: str, timeout: int = 20) -> str:
        return self.adb("shell", cmd, timeout=timeout)

    def start_recording(self, out_mp4: Path, max_seconds: int = 180) -> None:
        out_mp4.parent.mkdir(parents=True, exist_ok=True)
        if out_mp4.exists():
            out_mp4.unlink()
        self._rec_proc = subprocess.Popen(
            [
                SCRCPY,
                f"--serial={self.serial}",
                "--no-playback",
                "--no-audio",
                "--video-bit-rate=16M",
                f"--time-limit={max_seconds}",
                f"--record={out_mp4}",
            ],
            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        time.sleep(1.5)

    def stop_recording(self) -> None:
        if self._rec_proc and self._rec_proc.poll() is None:
            self._rec_proc.send_signal(signal.CTRL_BREAK_EVENT)
            try:
                self._rec_proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                self._rec_proc.terminate()

    def dump_nodes(self) -> list[dict]:
        """Obtiene nodos UI reales desde uiautomator XML en memoria."""
        try:
            self.shell("rm -f /sdcard/ui_kat.xml && uiautomator dump /sdcard/ui_kat.xml >/dev/null 2>&1", timeout=8)
            xml_str = self.shell("cat /sdcard/ui_kat.xml", timeout=5)
        except subprocess.TimeoutExpired:
            return []
        if "<hierarchy" not in xml_str:
            return []
        root = ET.fromstring(xml_str[xml_str.index("<hierarchy") :])
        nodes = []
        for el in root.iter("node"):
            b = el.attrib.get("bounds", "")
            m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", b)
            if not m:
                continue
            x1, y1, x2, y2 = map(int, m.groups())
            nodes.append(
                {
                    "text": el.attrib.get("text", ""),
                    "desc": el.attrib.get("content-desc", ""),
                    "hint": el.attrib.get("hint", ""),
                    "cls": el.attrib.get("class", ""),
                    "cx": (x1 + x2) // 2,
                    "cy": (y1 + y2) // 2,
                    "bounds": (x1, y1, x2, y2),
                }
            )
        return nodes

    def find_node(self, pattern: str, timeout: float = 8.0) -> dict | None:
        rx = re.compile(pattern, re.IGNORECASE)
        end = time.time() + timeout
        while time.time() < end:
            for n in self.dump_nodes():
                blob = f"{n['text']} {n['desc']} {n['hint']}".strip()
                if rx.search(blob):
                    return n
            time.sleep(0.5)
        return None

    def tap_xy(self, x: int, y: int, wait: float = 0.5, raw: bool = True) -> None:
        tx, ty = (x, y) if raw else self.scale(x, y)
        self.shell(f"input tap {tx} {ty}")
        time.sleep(wait)

    def tap_text(
        self, pattern: str, fallback: tuple[int, int] | None = None, wait: float = 0.7
    ) -> None:
        """Dynamic-First: busca por texto/desc; si falla usa coordenada fallback."""
        node = self.find_node(pattern, timeout=5.0)
        if node:
            self.tap_xy(node["cx"], node["cy"], wait=wait, raw=True)
            return
        if fallback:
            self.tap_xy(fallback[0], fallback[1], wait=wait, raw=False)
            return
        raise AssertionError(f"Elemento no encontrado: {pattern}")

    def type_field(
        self,
        pattern: str,
        value: str,
        fallback: tuple[int, int] | None = None,
        clear: bool = False,
        x_offset: int = 0,
    ) -> None:
        node = self.find_node(pattern, timeout=5.0)
        tx, ty = (node["cx"] + x_offset, node["cy"]) if node else (fallback or (0, 0))
        if (tx, ty) == (0, 0):
            raise AssertionError(f"Campo no encontrado: {pattern}")
        self._enter_text_at(tx, ty, value, clear=clear)

    def _wait_edittexts(self, min_count: int, timeout: float = 5.0) -> list[dict]:
        end = time.time() + timeout
        while time.time() < end:
            edits = [n for n in self.dump_nodes() if "EditText" in n["cls"]]
            if len(edits) >= min_count:
                return edits
            time.sleep(0.4)
        raise AssertionError(f"EditText[{min_count - 1}] no encontrado")

    def type_edittext(self, index: int, value: str, clear: bool = True) -> None:
        """Localiza el EditText real por índice (evita tocar etiquetas estáticas)."""
        edits = self._wait_edittexts(index + 1)
        n = edits[index]
        self._enter_text_at(n["cx"], n["cy"], value, clear=clear)

    def type_edittext_batch(self, pairs: list[tuple[int, str]], clear: bool = False) -> None:
        """Localiza todos los EditText en un solo dump XML y llena en lote."""
        needed = max(i for i, _ in pairs) + 1
        edits = self._wait_edittexts(needed)
        for idx, val in pairs:
            self._enter_text_at(edits[idx]["cx"], edits[idx]["cy"], val, clear=clear)

    def type_xy_batch(self, items: list[tuple[int, int, str]]) -> None:
        """Llena campos por coordenadas escaladas sin esperar uiautomator en MapLibre."""
        for tx, ty, val in items:
            sx, sy = self.scale(tx, ty)
            self._enter_text_at(sx, sy, val, clear=False)

    def _enter_text_at(self, tx: int, ty: int, value: str, clear: bool) -> None:
        self.tap_xy(tx, ty, wait=0.35)
        if clear:
            self.shell(
                "input keyevent 123 && for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16; do input keyevent 67; done"
            )
        safe = value.replace("'", "'\"'\"'")
        self.shell(f"input text '{safe}'")
        time.sleep(0.35)

    def dismiss_kb(self) -> None:
        shown = self.shell("dumpsys input_method | grep mInputShown=true")
        if "mInputShown=true" in shown:
            self.shell("input keyevent 4")
            time.sleep(0.5)

    def assert_visible(self, pattern: str, timeout: float = 8.0) -> dict:
        node = self.find_node(pattern, timeout=timeout)
        if not node:
            raise AssertionError(f"Aserción fallida, no visible: {pattern}")
        return node

    def scroll_down(self) -> None:
        x1, y1 = self.scale(540, 1750)
        x2, y2 = self.scale(540, 850)
        self.shell(f"input swipe {x1} {y1} {x2} {y2} 300")
        time.sleep(0.5)

    def assert_visible_scroll(self, pattern: str, max_scrolls: int = 3) -> dict:
        for _ in range(max_scrolls + 1):
            node = self.find_node(pattern, timeout=2.5)
            if node:
                return node
            self.scroll_down()
        raise AssertionError(f"Aserción fallida tras scroll, no visible: {pattern}")

    def tap_text_scroll(
        self, pattern: str, swipe: tuple[int, int, int, int] = (540, 1950, 540, 1400), max_scrolls: int = 3, wait: float = 0.6
    ) -> None:
        for _ in range(max_scrolls + 1):
            node = self.find_node(pattern, timeout=2.0)
            if node:
                self.tap_xy(node["cx"], node["cy"], wait=wait)
                return
            sx1, sy1 = self.scale(swipe[0], swipe[1])
            sx2, sy2 = self.scale(swipe[2], swipe[3])
            self.shell(f"input swipe {sx1} {sy1} {sx2} {sy2} 300")
            time.sleep(0.4)
        raise AssertionError(f"Elemento no encontrado tras scroll: {pattern}")
