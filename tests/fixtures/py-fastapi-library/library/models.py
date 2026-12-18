from pydantic import BaseModel, ConfigDict, Field
from pydantic.alias_generators import to_camel


class CamelModel(BaseModel):
    model_config = ConfigDict(alias_generator=to_camel, populate_by_name=True)


class BookIn(CamelModel):
    title: str = Field(min_length=1, max_length=200)
    author_name: str = Field(min_length=1)
    published_year: int = Field(ge=1450, le=2100)
    isbn: str | None = Field(default=None, pattern=r"^\d{13}$")


class Book(BookIn):
    book_id: int
    on_loan: bool = False


class BookPage(CamelModel):
    items: list[Book]
    page: int
    page_size: int
    total: int
