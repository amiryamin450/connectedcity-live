# Market Updates hold up to 1,000 characters of formatted text with emojis. The old varchar(255) in utf8mb3
# cut text at 255 characters and couldn't store emojis, so the column becomes TEXT in utf8mb4.
class ChangeStatusUpdatesContentToText < ActiveRecord::Migration[7.0]
  def up
    execute "ALTER TABLE status_updates MODIFY content TEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
  end

  # Fails if any update is longer than 255 characters by then.
  def down
    execute "ALTER TABLE status_updates MODIFY content VARCHAR(255) CHARACTER SET utf8mb3 COLLATE utf8mb3_unicode_ci"
  end
end
