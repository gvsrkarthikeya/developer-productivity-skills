from .models import Book

BOOKS: dict[int, Book] = {}


def add(book_in):
    book_id = len(BOOKS) + 1
    book = Book(book_id=book_id, **book_in.model_dump())
    BOOKS[book_id] = book
    return book
