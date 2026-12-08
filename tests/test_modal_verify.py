from __future__ import annotations

import unittest
from types import SimpleNamespace

from app.order_page import OrderPage


class _Dialogs:
    """Fake of page.locator("[role='dialog']"): a list of dialog texts."""

    def __init__(self, texts: list[str]):
        self._texts = texts

    def filter(self, has_text):
        return _Dialogs([t for t in self._texts if has_text.search(t)])

    def count(self) -> int:
        return len(self._texts)

    def all_inner_texts(self) -> list[str]:
        return self._texts


class _Page:
    def __init__(self, texts: list[str]):
        self._dialogs = _Dialogs(texts)

    def locator(self, selector: str) -> _Dialogs:
        assert selector == "[role='dialog']"
        return self._dialogs

    def wait_for_timeout(self, ms: int) -> None:
        pass


def _order_page(texts: list[str]) -> OrderPage:
    page = OrderPage.__new__(OrderPage)
    page.page = _Page(texts)
    page._cfg = SimpleNamespace(modal_timeout=0)
    return page


class VerifyModalOrderCodeTests(unittest.TestCase):
    def test_modal_with_expected_code_passes(self):
        self.assertTrue(_order_page(["Sửa đơn hàng 261203089 Trần Nguyệt"])._verify_modal_order_code("261203089"))

    def test_modal_of_another_order_fails(self):
        self.assertFalse(_order_page(["Sửa đơn hàng 261203090"])._verify_modal_order_code("261203089"))

    def test_code_inside_a_longer_number_does_not_match(self):
        self.assertFalse(_order_page(["Sửa đơn hàng 2612030891"])._verify_modal_order_code("261203089"))

    def test_no_dialog_fails(self):
        self.assertFalse(_order_page([])._verify_modal_order_code("261203089"))


if __name__ == "__main__":
    unittest.main()
