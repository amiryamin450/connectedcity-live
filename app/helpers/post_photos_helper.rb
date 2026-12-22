# Pop-ups are built into the page for every post in a list, and each shows the post's extra photos
# (application/_post_photos). This loads the photos for all the posts a page is about to show in one query, instead
# of one query per pop-up.
module PostPhotosHelper
  # Lists are relations or arrays of posts; a relation is loaded here once and the page then reuses its records.
  def preload_photos(*lists)
    posts = lists.compact.flat_map(&:to_a).uniq
    posts = posts.select { |post| post.is_a?(HasPhotos) && post.persisted? && !post.association(:photos).loaded? }
    return if posts.empty?

    scope = posts.group_by { |post| post.class.polymorphic_name }.map do |type, list|
      Attachment.where(attachable_type: type, attachable_id: list.map(&:id))
    end.reduce(:or)
    photos = scope.order(:id).to_a.group_by { |photo| [photo.attachable_type, photo.attachable_id] }
    posts.each do |post|
      post.association(:photos).target = photos.fetch([post.class.polymorphic_name, post.id], [])
    end
  end
end
