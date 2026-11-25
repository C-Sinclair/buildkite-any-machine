defmodule Shelf.Library.BookTest do
  use Shelf.DataCase, async: true

  alias Shelf.Library

  describe "add_book" do
    test "adds a book to read with its title and author" do
      book = Library.add_book!("Dune", "Frank Herbert")

      assert book.title == "Dune"
      assert book.author == "Frank Herbert"
      assert book.status == :to_read
      assert book.finished_on == nil
    end

    test "adds a book without an author" do
      book = Library.add_book!("Beowulf")

      assert book.author == nil
    end

    test "requires a title" do
      assert {:error, %Ash.Error.Invalid{}} = Library.add_book(nil, "Anonymous")
    end
  end

  describe "list_books" do
    test "lists every book on the shelf" do
      Library.add_book!("Dune")
      Library.add_book!("Emma")

      titles = Library.list_books!() |> Enum.map(& &1.title) |> Enum.sort()

      assert titles == ["Dune", "Emma"]
    end
  end

  describe "start_book" do
    test "marks the book as being read" do
      book = Library.add_book!("Dune") |> Library.start_book!()

      assert book.status == :reading
      assert book.finished_on == nil
    end
  end

  describe "finish_book" do
    test "marks the book as finished today" do
      book =
        Library.add_book!("Dune")
        |> Library.start_book!()
        |> Library.finish_book!()

      assert book.status == :finished
      assert book.finished_on == Date.utc_today()
    end
  end
end
