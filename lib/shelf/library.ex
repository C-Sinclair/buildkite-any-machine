defmodule Shelf.Library do
  @moduledoc """
  The books on a reading shelf and where each one is in its reading.
  """

  use Ash.Domain, otp_app: :shelf

  resources do
    resource Shelf.Library.Book do
      define :add_book, action: :add, args: [:title, {:optional, :author}]
      define :list_books, action: :read
      define :start_book, action: :start
      define :finish_book, action: :finish
    end
  end
end
