from __future__ import annotations

import unittest
from types import SimpleNamespace

from app.order_page import OrderPage


class _Texts:
    """Fake locator over a list of element texts."""

    def __init__(self, texts: list[str]):
        self._texts = texts

    def filter(self, has_text):
        return _Texts([t for t in self._texts if has_text.search(t)])

    def count(self) -> int:
        return len(self._texts)

    def all_inner_texts(self) -> list[str]:
        return self._texts


class _Dialogs(_Texts):
    def __init__(self, texts: list[str], headers: list[str]):
        super().__init__(texts)
        self._headers = headers

    def locator(self, selector: str) -> _Texts:
        assert selector == "span.font-semibold.text-title-1"
        return _Texts(self._headers)


class _Page:
    def __init__(self, dialogs: _Dialogs):
        self._dialogs = dialogs

    def locator(self, selector: str) -> _Dialogs:
        assert selector == "[role='dialog']"
        return self._dialogs

    def wait_for_timeout(self, ms: int) -> None:
        pass


def _verify(expected: str, *, texts: list[str], headers: list[str]) -> bool:
    page = OrderPage.__new__(OrderPage)
    page.page = _Page(_Dialogs(texts, headers))
    page._cfg = SimpleNamespace(modal_timeout=0)
    return page._verify_modal_order_code(expected)


class VerifyModalOrderCodeTests(unittest.TestCase):
    def test_header_with_expected_code_passes(self):
        self.assertTrue(_verify("261203089", texts=["Sửa đơn hàng 261203089"], headers=["261203089"]))

    def test_header_of_another_order_fails_even_if_code_is_in_history(self):
        # the modal's "Lịch sử hóa đơn" tab may list other orders of the same customer
        self.assertFalse(_verify("261203089", texts=["Sửa đơn hàng 261203090 ... 261203089"], headers=["261203090"]))

    def test_no_header_falls_back_to_dialog_text(self):
        self.assertTrue(_verify("261203089", texts=["Sửa đơn hàng 261203089"], headers=[]))

    def test_fallback_needs_whole_number(self):
        self.assertFalse(_verify("261203089", texts=["Sửa đơn hàng 2612030891"], headers=[]))

    def test_no_dialog_fails(self):
        self.assertFalse(_verify("261203089", texts=[], headers=[]))


if __name__ == "__main__":
    unittest.main()
