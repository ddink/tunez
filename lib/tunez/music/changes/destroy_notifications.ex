defmodule Tunez.Music.Changes.DestroyNotifications do
  @moduledoc """
  This was my own easy fix for the cascading deletions that aren't work via
  cascade_destroy change on the destroy action in the album resource.
  """

  use Ash.Resource.Change

  @impl true
  def change(changeset, _opts, _context) do
    {:ok, album_id} = Ash.Changeset.fetch_data(changeset, :id)

    {:ok, notifications} = Tunez.Accounts.notifications_for_album(album_id, authorize?: false)

    Enum.each(notifications, fn notification ->
      Ash.destroy!(notification, authorize?: false)
    end)

    changeset
  end

  @impl true
  def atomic(changeset, opts, context) do
    {:ok, change(changeset, opts, context)}
  end
end
