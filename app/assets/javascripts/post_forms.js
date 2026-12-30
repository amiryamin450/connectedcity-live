// Checks a post form in the browser before it's sent. The server checks everything again, but when it sends a form
// back, the photos that were chosen are gone: browsers don't let a page fill in a file box.
//
// A form opts in with data-post-form. Its rules sit with its fields: the class "required", which simple_form puts on
// what the model requires, and data-rule-... attributes for the limits. Messages show under each field, in the
// server's place and style.
//
// Bound to the jQuery loaded with this file: the business page loads a second one, which doesn't have the plugin.
(function ($) {
  // Some pages load this bundle twice (the civic news columns and the images slider include it again).
  if (window.postFormsReady) return
  window.postFormsReady = true

  var PHOTO_TYPES = ['image/jpeg', 'image/png', 'image/gif']
  var MAX_PHOTO_BYTES = 5 * 1024 * 1024
  var MAIN_PHOTO = 'input[type=file]:not(.photo-picker-input)'
  var ONE_LINE = 'input[type=text], input[type=email], input[type=url], input[type=tel]'
  var MAX_ONE_LINE = 255 // what the database keeps; the server shows an error page for more

  // The text as the server counts it: it gets two characters for a line break and counts an emoji as one. Nothing but
  // spaces is the same as empty.
  function asServerSees(text) {
    if (typeof text !== 'string') return text
    if (!text.trim()) return ''
    return text.replace(/\r?\n/g, '\r\n').replace(/[\uD800-\uDBFF][\uDC00-\uDFFF]/g, '*')
  }

  function photoProblem(input) {
    var file = input.files && input.files[0]
    if (!file) return ''
    if (PHOTO_TYPES.indexOf(file.type) < 0) return 'Please choose a JPG, PNG or GIF photo.'
    return file.size >= MAX_PHOTO_BYTES ? 'Please choose a photo under 5 MB.' : ''
  }

  $.validator.addMethod('photo', function (_, input) {
    return !photoProblem(input)
  }, function (_, input) { return photoProblem(input) })

  // Text written in the rich text editor (RichTextEditor sets this on its text box).
  $.validator.addMethod('richtext', function (_, textarea) {
    return !RichTextEditor.problem(textarea)
  }, function (_, textarea) { return RichTextEditor.problem(textarea) })

  $.validator.addMethod('match', function (value, input, pattern) {
    return this.optional(input) || new RegExp(pattern).test(value)
  })

  // For tables that can't keep emojis: the server would answer with an error page.
  $.validator.addMethod('noemojis', function (_, input) {
    return !/[\uD800-\uDFFF]/.test(input.value)
  }, 'Please leave out the emojis.')

  // Dates and times, which sort as text: later than the one in the other field.
  $.validator.addMethod('after', function (value, input, otherField) {
    return this.optional(input) || value > $(otherField).val()
  })

  // An address typed without choosing one from Google's list has no place on the map.
  $.validator.addMethod('place', function (value, input) {
    return this.optional(input) || input.value === input.chosenAddress
  }, 'Please choose an address from the list that shows as you type.')

  function wrapper(field) { return $(field).closest('.mb-3') }

  // Where the message goes: under the field, also when its label is on the left (the business form).
  function messagePlace(field) {
    var column = wrapper(field).children('.col-sm-9')
    return column.length ? column : wrapper(field)
  }

  // On a form with tabs, the tab the field is in.
  function openTab(field) {
    var tab = field.closest('.tab-pane:not(.active)')
    if (tab) $('[data-toggle="tab"][href="#' + tab.id + '"]').trigger('click')
  }

  // What turns red: the field, and for a hidden one the list that fills it in.
  function marked(field) { return field.type === 'hidden' ? $(field).add(wrapper(field).find('select')) : $(field) }

  // The first field with a message, in the middle of the screen so its message shows too.
  function showFirstProblem(field) {
    openTab(field);
    (wrapper(field)[0] || field).scrollIntoView({ block: 'center', behavior: 'smooth' })
    if ($(field).is(':visible')) field.focus({ preventScroll: true })
  }

  // "120 / 1,500" under a text box that has a limit, with the least it needs until that's reached.
  function addCounter(textarea) {
    var max = $(textarea).data('rule-maxlength')
    var min = $(textarea).data('rule-minlength') || 0
    var counter = $('<div class="form-text"></div>').insertAfter(textarea)
    function count() {
      var length = asServerSees(textarea.value).length
      counter.text(length.toLocaleString('en-US') + ' / ' + max.toLocaleString('en-US') + (length < min ? ' (at least ' + min + ')' : ''))
        .toggleClass('text-danger', length > max)
    }
    textarea.addEventListener('input', count)
    count()
  }

  // Events leave the site once they end, so one planned for next month mustn't keep the end time it was offered today.
  function keepEndAfterStart(start) {
    var end = document.querySelector(start.getAttribute('data-end-field'))
    start.addEventListener('change', function () {
      if (!start.value || end.value > start.value) return
      var time = new Date(start.value)
      time.setHours(time.getHours() + 1)
      time.setMinutes(time.getMinutes() - time.getTimezoneOffset())
      end.value = time.toISOString().slice(0, 16)
      end.dispatchEvent(new Event('change', { bubbles: true }))
    })
  }

  // Prices show their cents: 25.5 becomes 25.50.
  function showCents() { if (this.value) this.value = parseFloat(this.value).toFixed(2) }

  function setUp(form) {
    $(form).find(MAIN_PHOTO).attr({
      accept: PHOTO_TYPES.join(), 'data-rule-photo': 'true', 'data-msg-required': 'Please choose a photo.'
    })
    $(form).find(ONE_LINE).not('[data-rule-maxlength]').attr('data-rule-maxlength', MAX_ONE_LINE)
    if (form.hasAttribute('data-no-emojis')) $(form).find('textarea, ' + ONE_LINE).not('[data-emojis]').attr('data-rule-noemojis', 'true')
    // What's in a closed tab is checked too: the first problem opens its tab.
    $(form).find('.tab-pane').find('select, textarea, ' + ONE_LINE + ', ' + MAIN_PHOTO).attr('data-check-hidden', 'true')

    var validator = $(form).validate({
      ignore: ':hidden:not([data-check-hidden])',
      normalizer: asServerSees,
      errorElement: 'div',
      errorClass: 'invalid-feedback d-block post-form-message',
      focusInvalid: false,
      errorPlacement: function (message, field) { messagePlace(field).append(message) },
      highlight: function (field) {
        marked(field).addClass('is-invalid').removeClass('is-valid')
        dropServerMessage(field)
      },
      unhighlight: function (field) {
        marked(field).removeClass('is-invalid')
        dropServerMessage(field)
      },
      invalidHandler: function (_, checked) {
        setTimeout(function () { showFirstProblem(checked.errorList[0].element) }, 0)
      }
    })

    function dropServerMessage(field) { wrapper(field).find('.invalid-feedback').not('.post-form-message').remove() }

    // Dates, lists and the editor don't tell the plugin when they change, so a message would stay after the fix.
    form.addEventListener('change', function (e) {
      if (e.target.name && e.target.type !== 'file' && $(e.target).hasClass('is-invalid')) validator.element(e.target)
    })
    // Sent by post_photos.js once the main photo is ready to upload.
    form.addEventListener('photo-ready', function (e) { validator.element(e.target) })

    $(form).find('textarea[data-rule-maxlength]').each(function () { addCounter(this) })
    $(form).find('[data-end-field]').each(function () { keepEndAfterStart(this) })
    $(form).find('[data-price]').each(showCents).on('blur', showCents)

    var sentBack = form.querySelector('.tab-pane .invalid-feedback')
    if (sentBack) openTab(sentBack)
  }

  document.addEventListener('DOMContentLoaded', function () {
    $('form[data-post-form]').each(function () { setUp(this) })
  })

  // The address box on posts by governments (application/_civic_fields). Google calls this once its script is loaded.
  window.initPostAddress = function () {
    $('[data-rule-place]').each(function () {
      var input = this
      var place = $(input.form).find('[name$="[latitude]"], [name$="[longitude]"]')
      var savedPlace = place.map(function () { return this.value }).get()
      // A form that comes back with a mistake still has the place of its address.
      if (savedPlace.every(Boolean)) input.chosenAddress = input.value
      // Typing over a chosen address gives its place up again.
      input.addEventListener('input', function () { place.each(function (i) { this.value = savedPlace[i] }) })
      // Basic data only: Google bills extra for contact and rating fields
      var search = new google.maps.places.Autocomplete(input, {
        componentRestrictions: { country: 'ca' }, fields: ['geometry', 'formatted_address', 'name']
      })
      search.addListener('place_changed', function () {
        var result = search.getPlace()
        if (!result.geometry) return
        place.filter('[name$="[latitude]"]').val(result.geometry.location.lat())
        place.filter('[name$="[longitude]"]').val(result.geometry.location.lng())
        input.chosenAddress = input.value
        input.dispatchEvent(new Event('change', { bubbles: true }))
      })
      // Enter chooses from Google's list here; it mustn't send the form.
      input.addEventListener('keydown', function (e) { if (e.key === 'Enter') e.preventDefault() })
    })
  }

  // Market Update pop-up: the place as an address or as coordinates.
  $(document).on('change', '.post-place-type', function () {
    $(this.form).find('.post-place-address').toggleClass('d-none', this.value !== 'address')
    $(this.form).find('.post-place-coordinates').toggleClass('d-none', this.value === 'address')
  })
})(jQuery)
