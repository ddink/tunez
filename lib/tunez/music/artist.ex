defmodule Tunez.Music.Artist do
  use Ash.Resource,
    otp_app: :tunez,
    domain: Tunez.Music,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshGraphql.Resource, AshJsonApi.Resource],
    authorizers: [Ash.Policy.Authorizer]

  graphql do
    type :artist

    filterable_fields [
      :album_count,
      :cover_image_url,
      :inserted_at,
      :latest_album_year_released,
      :updated_at
    ]
  end

  json_api do
    type "artist"
    default_fields [:id, :name, :biography, :album_count]
    includes albums: [:tracks]
    derive_filter? false
  end

  postgres do
    table "artists"
    repo Tunez.Repo

    custom_indexes do
      index "name gin_trgm_ops", name: "artists_name_gin_index", using: "GIN"
    end
  end

  resource do
    description "A person or a group of people that makes and releases music."
  end

  actions do
    # create :create do
    #   accept [:name, :biography]
    # end

    # read :read do
    #   primary? true
    # end

    # update :update do
    #   accept [:name, :biography]
    # end

    # destroy :destroy do
    # end

    read :search do
      description "List Artists, optionally filtering by name."

      argument :query, :ci_string do
        description "Return only artists with names including the given value."
        constraints allow_empty?: true
        default ""
      end

      filter expr(contains(name, ^arg(:query)))

      pagination offset?: true, default_limit: 12

      # prepare build(load: [:album_count, :latest_album_year_released, :cover_image_url])
    end

    update :update do
      # require_atomic? false

      accept [:name, :biography]

      # change fn changeset, _context ->
      #   new_name = Ash.Changeset.get_attribute(changeset, :name)
      #   previous_name = Ash.Changeset.get_data(changeset, :name)
      #   previous_names = Ash.Changeset.get_data(changeset, :previous_names)

      #   names =
      #     [previous_name | previous_names]
      #     |> Enum.uniq()
      #     |> Enum.reject(fn name -> name == new_name end)

      #   Ash.Changeset.change_attribute(changeset, :previous_names, names)
      # end,
      # where: [changing(:name)]

      change Tunez.Music.Changes.UpdatePreviousNames, where: [changing(:name)]
    end

    destroy :destroy do
      primary? true
      change cascade_destroy(:albums, return_notifications?: true,
        after_action?: false)
    end

    defaults [:create, :read]
    default_accept [:name, :biography]
  end

  attributes do
    uuid_primary_key :id

    attribute :name, :string do
      allow_nil? false
      public? true
    end

    attribute :biography, :string, public?: true

    attribute :previous_names, {:array, :string} do
      default []
      public? true
    end

    create_timestamp :inserted_at, public?: true
    update_timestamp :updated_at, public?: true
  end

  relationships do
    has_many :albums, Tunez.Music.Album do
      sort year_released: :desc
      public? true
    end

    belongs_to :created_by, Tunez.Accounts.User
    belongs_to :updated_by, Tunez.Accounts.User

    has_many :follower_relationships, Tunez.Music.ArtistFollower

    many_to_many :followers, Tunez.Accounts.User do
      join_relationship :follower_relationships
      destination_attribute_on_join_resource :follower_id
    end
  end

  calculations do
    # calculate :album_count, :integer, expr(count(albums))
    # calculate :latest_album_year_released, :integer,
    #   expr(first(albums, field: :year_released))
    # calculate :cover_image_url, :string,
    #   expr(first(albums, field: :cover_image_url))
    calculate :name_length, :integer, expr(string_length(name))
    calculate :followed_by_me,
              :boolean,
              expr(exists(follower_relationships, follower_id == ^actor(:id))) do
                public? true
              end
  end

  aggregates do
    # calculate :album_count, :integer, expr(count(albums))
    count :album_count, :albums do
      public? true
    end

    # calculate :latest_album_year_released, :integer,
    #  expr(first(albums, field: :year_released))
    first :latest_album_year_released, :albums, :year_released do
      public? true
    end

    # calculate :cover_image_url, :string,
    #   expr(first(albums, field: :cover_image_url))
    first :cover_image_url, :albums, :cover_image_url

    count :follower_count, :follower_relationships do
      public? true
    end
  end

  policies do
    # the following bypass would make the other policies that authorize
    # admin actors unnecessary
    # bypass actor_attribute_equals(:role, :admin) do
    #   authorize_if always()
    # end

    policy action(:create) do
      authorize_if actor_attribute_equals(:role, :admin)
    end

    policy action(:update) do
      authorize_if actor_attribute_equals(:role, :admin)
      authorize_if actor_attribute_equals(:role, :editor)
    end

    policy action(:destroy) do
      authorize_if actor_attribute_equals(:role, :admin)
    end

    # This is an example of a filter check for a read action policy.
    # policy action_type(:read) do
    #   authorize_if expr(secret == false)
    # end

    # This is an example of a simple check for a read action policy.
    # policy action_type(:read) do
    #   authorize_if actor_attribute_equals(:role, :admin)
    # end

    # Both types of reaction policy checks can also be used together.
    # policy action_type(:read) do
    #   authorize_if expr(secret == false)
    #   authorize_if actor_attribute_equals(:role, :admin)
    # end

    # The access_type macro determines when the policies are applied.
    # By default the access_type is filter. A strict access type requires
    # every check to be met or else it returns a forbidden error.
    # policy action_type(:read) do
    #   access_type :filter

    #   forbid_if expr(album_count > 0)
    #   authorize_if actor_attribute_equals(:role, :admin)
    # end

    policy action_type(:read) do
      authorize_if always()
    end
  end

  changes do
    change relate_actor(:created_by, allow_nil?: true), on: [:create]
    change relate_actor(:updated_by, allow_nil?: true)
  end
end
