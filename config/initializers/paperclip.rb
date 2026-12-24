# The names of uploaded files keep only letters, digits, dots and dashes; anything else becomes "_". Many tables can't store
# an emoji, and some not even the thin space in a Mac screenshot's name, so a photo like that ended in an error page.
Paperclip::Attachment.default_options[:restricted_characters] = /[^\w.\-]/
