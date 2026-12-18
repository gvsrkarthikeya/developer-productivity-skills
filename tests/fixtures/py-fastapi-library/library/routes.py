from fastapi import APIRouter, Depends, HTTPException, Query

from . import store
from .auth import require_admin
from .models import Book, BookIn, BookPage

router = APIRouter(prefix="/books", tags=["books"])


@router.get("", response_model=BookPage)
def list_books(
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=50, alias="pageSize"),
    author: str | None = None,
):
    books = list(store.BOOKS.values())
    if author:
        books = [b for b in books if b.author_name.lower() == author.lower()]
    start = (page - 1) * page_size
    return BookPage(items=books[start : start + page_size], page=page, page_size=page_size, total=len(books))


@router.get("/{book_id}", response_model=Book)
def get_book(book_id: int):
    book = store.BOOKS.get(book_id)
    if book is None:
        raise HTTPException(status_code=404, detail="Book not found")
    return book


@router.post("", response_model=Book, status_code=201, dependencies=[Depends(require_admin)])
def create_book(book: BookIn):
    return store.add(book)
