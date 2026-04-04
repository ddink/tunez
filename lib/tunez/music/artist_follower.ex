defmodule Tunez.Music.ArtistFollower do
  use Ash.Resource,
    otp_app: :tunez,
    domain: Tunez.Music,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource],
    authorizers: [Ash.Policy.Authorizer]

  graphql do
    type :artist_follower
  end

  postgres do
    table "artist_followers"
    repo Tunez.Repo

    references do
      reference :artist, on_delete: :delete, index?: true
      reference :follower, on_delete: :delete
    end
  end

  actions do
    read :for_artist do
      argument :artist_id, :uuid do
        allow_nil? false
      end

      filter expr(artist_id == ^arg(:artist_id))
      pagination keyset?: true, required?: false
    end

    create :create do
      # The block immediately below this line contains a constraint that
      # requires the use of an instance of an artist resource:
      # argument :artist, :struct do
      #   allow_nil? false
      #   constraints instance_of: Tunez.Music.Artist
      # end

      # The block immediately below this line removes that constraint in favor
      # of an artist resource instance's id:
      # argument :artist_id, :uuid do
      #   allow_nil? false
      # end

      # This line is the easiest way of writing the immediate block above:
      accept [:artist_id]

      # So we're using the artist_id and then using the actor as the
      # follower/user instance from which Ash will populate the follower_id in
      # order to create the artist_follower instance:
      change relate_actor(:follower, allow_nil?: false)
    end

    destroy :destroy do
      # If we were using an artist record as the argument that is passed to
      # this action through the code interface then we'd only have to write
      # the following line:
      #
      # accept [:artist_id]
      #
      # Normally the artist record would be "used as a filter by Ash internally
      # to delete the record in the data layer with the same primary key".
      #
      # However, we're passing the artist record into the code interface as the
      # first argument of Tunez.Music.unfollow_artist/2 where it then,
      # through use of a custom input transformation is passed to this
      # resource's destroy action as an artist_id argument with the artist
      # record's id...
      argument :artist_id, :uuid do
        allow_nil? false
      end

      # which requires that we add our own filter as a change the same way that
      # we do when filtering read actions:
      change filter(expr(artist_id == ^arg(:artist_id) &&
        follower_id == ^actor(:id)))
    end

    defaults [:read]
  end

  relationships do
    belongs_to :artist, Tunez.Music.Artist do
      primary_key? true
      allow_nil? false
    end

    belongs_to :follower, Tunez.Accounts.User do
      primary_key? true
      allow_nil? false
    end
  end

  policies do
    policy action_type(:read) do
      authorize_if always()
    end

    policy action_type(:create) do
      authorize_if actor_present()
    end

    policy action_type(:destroy) do
      authorize_if actor_present()
    end
  end
end
