# News and Blogs are written in the rich text editor, which offers emojis. Their content columns are already
# TEXT, but in utf8mb3, which can't store emojis, so they move to utf8mb4.
class ChangeNewsAndBlogContentToUtf8mb4 < ActiveRecord::Migration[7.0]
  def up
    execute "ALTER TABLE news_articles MODIFY content TEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
    execute "ALTER TABLE blog_entries MODIFY content TEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
  end

  # Fails if any post has emojis by then.
  def down
    execute "ALTER TABLE news_articles MODIFY content TEXT CHARACTER SET utf8mb3 COLLATE utf8mb3_unicode_ci"
    execute "ALTER TABLE blog_entries MODIFY content TEXT CHARACTER SET utf8mb3 COLLATE utf8mb3_unicode_ci"
  end
end
