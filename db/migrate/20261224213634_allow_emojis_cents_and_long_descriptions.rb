# Much of what people type was stored in utf8mb3, which has no emojis, or in latin1, which has no Chinese letters,
# check marks or the thin space in a copied time either. Saving one of those ended in an error page and the text was
# lost: in posts, businesses and profiles, messages, account names and delivery addresses. Service prices were rounded
# to whole dollars, and video descriptions stopped at 255 characters while the recorder offers 1,500.
class AllowEmojisCentsAndLongDescriptions < ActiveRecord::Migration[7.0]
  FROM_UTF8MB3 = {
    news_articles: { title: 'VARCHAR(255)' },
    blog_entries: { title: 'VARCHAR(255)' },
    events: { name: 'VARCHAR(255)', url: 'VARCHAR(255)', description: 'TEXT' },
    products: { name: 'VARCHAR(255)', sku: 'VARCHAR(255)', description: 'TEXT' },
    services: { name: 'VARCHAR(255)', sku: 'VARCHAR(255)', description: 'TEXT' },
    locations: { name: 'VARCHAR(255)', content: 'TEXT' },
    messages: { body: 'TEXT' },
    users: { first_name: 'VARCHAR(255)', last_name: 'VARCHAR(255)' }
  }.freeze

  # The long job texts get a bigger type: a few old ones fill TEXT to the last byte and need more room in utf8mb4.
  FROM_LATIN1 = {
    coupons: { name: 'VARCHAR(255)', code_prefix: 'VARCHAR(255)', description: 'TEXT' },
    employment_listings: { title: 'VARCHAR(255)', number: 'VARCHAR(255)', locations: 'MEDIUMTEXT', description: 'MEDIUMTEXT',
                           advantages: 'MEDIUMTEXT', qualifications: 'MEDIUMTEXT' },
    media_attachments: { title: 'VARCHAR(255)', attachment: 'TEXT', description: 'TEXT' },
    mailboxer_conversations: { subject: 'VARCHAR(255)' },
    mailboxer_notifications: { subject: 'VARCHAR(255)', body: 'TEXT' },
    shipments: { shipping_name: 'VARCHAR(255)', shipping_address: 'TEXT' }
  }.freeze

  def up
    store FROM_UTF8MB3.merge(FROM_LATIN1), 'utf8mb4', 'utf8mb4_unicode_ci'
    change_column :services, :price, :decimal, precision: 10, scale: 2
  end

  # Fails if an emoji or something else the old columns can't store has been saved by then. Prices lose their cents.
  def down
    change_column :services, :price, :decimal, precision: 10, scale: 0
    store FROM_UTF8MB3, 'utf8mb3', 'utf8mb3_unicode_ci'
    store FROM_LATIN1, 'latin1', 'latin1_swedish_ci'
  end

  private

  def store(tables, charset, collation)
    tables.each do |table, columns|
      changes = columns.map do |name, type|
        "MODIFY #{name} #{type} CHARACTER SET #{charset} COLLATE #{collation}#{" DEFAULT ''" if name == :subject}"
      end
      execute "ALTER TABLE #{table} #{changes.join(', ')}"
    end
  end
end
