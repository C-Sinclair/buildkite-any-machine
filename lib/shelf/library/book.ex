defmodule Shelf.Library.Book do
  @moduledoc """
  A book on the shelf, with its reading status and the date it was finished.
  """

  use Ash.Resource,
    otp_app: :shelf,
    domain: Shelf.Library,
    data_layer: AshPostgres.DataLayer

  postgres do
    table "books"
    repo Shelf.Repo
  end

  actions do
    defaults [:read]

    create :add do
      accept [:title, :author]
    end

    update :start do
      change set_attribute(:status, :reading)
    end

    update :finish do
      change set_attribute(:status, :finished)
      change set_attribute(:finished_on, &Date.utc_today/0)
    end
  end

  attributes do
    uuid_primary_key :id

    attribute :title, :string do
      allow_nil? false
      public? true
    end

    attribute :author, :string do
      public? true
    end

    attribute :status, :atom do
      constraints one_of: [:to_read, :reading, :finished]
      default :to_read
      allow_nil? false
      public? true
    end

    attribute :finished_on, :date do
      public? true
    end

    timestamps()
  end
end
