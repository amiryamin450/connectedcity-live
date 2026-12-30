class LogoPreviewInput < SimpleForm::Inputs::FileInput
  def input(wrapper_options)
    out = ''
    file = object.send(attribute_name)
    # check if there's an uploaded file (eg: edit mode). "preview" picks one of its other sizes
    if file.file? && !file.dirty?
      out << "<div>#{template.image_tag(file.url(options.fetch(:preview, :thumb)), :class => 'thumbnail', id: 'logo')}</div>"
    end
    # append file input. it will work accordingly with your simple_form wrappers
    # (without the green tick for a filled-in field: the box itself always starts empty)
    out << @builder.file_field(attribute_name, merge_wrapper_options(input_html_options, wrapper_options&.except(:valid_class)))
    # a form that comes back with a mistake: browsers don't let the page fill the file box in again
    out << '<div class="invalid-feedback d-block">Please choose the image again.</div>' if file.dirty?
    out.html_safe
  end
end
