# People can make their personal profile private: then only they and admins can open it (Gary, 2026-12-22).
class AddIsPrivateToLocations < ActiveRecord::Migration[7.0]
  # if_not_exists: the channel pages need the column from the first second of a deploy, so it's added to the database
  # just before (cc-private-profiles-2026-12-27.sql) and the migration then only records it.
  def change
    add_column :locations, :is_private, :boolean, default: false, null: false, if_not_exists: true
  end
end
