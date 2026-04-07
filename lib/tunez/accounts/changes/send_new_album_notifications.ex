defmodule Tunez.Accounts.Changes.SendNewAlbumNotifications do
  use Ash.Resource.Change

  @impl true
  def change(changeset, _opts, _context) do
    Ash.Changeset.after_action(changeset, fn _changeset, album ->
      # The line below would load all ArtistFollower records at once.
      # If our artist was really popular and had a lot of followers,
      # then loading all of their followers would be slow because it would
      # take up a lot of memory
      #
      # album = Ash.load!(album, artist: [:follower_relationships])


      # album.artist.follower_relationships
      Tunez.Music.followers_for_artist!(album.artist_id, stream?: true)
      |> Stream.map(fn %{follower_id: follower_id} ->
        %{album_id: album.id, user_id: follower_id}
      end)
      |> Ash.bulk_create!(Tunez.Accounts.Notification, :create,
        authorize?: false, notify?: true
      )

      {:ok, album}
    end)
  end
end
