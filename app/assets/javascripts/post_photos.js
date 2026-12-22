// Extra photos on posts (HasPhotos).
//
// "More photos" on the post forms (application/_photo_picker): checks how many photos are chosen, shows previews,
// and shrinks big JPEGs to 2000 px on the longest side before upload, so a post with several phone photos saves
// within Heroku's 30-second limit. GIFs and PNGs are sent as they are. The server checks everything again.
//
// Sliders (application/_post_photos): started when they're shown, so swiping works on phones. Pop-ups are built
// into the page for every post, so the ones inside a pop-up start when it opens.
//
// Plain DOM code, no jQuery: the Market Update pop-up and the product form load their own copy of jQuery.
(function () {
  // Some pages load this bundle twice (the civic news columns and the images slider include it again).
  if (window.postPhotosReady) return
  window.postPhotosReady = true

  var MAX_SIDE = 2000
  var MAX_BYTES = 5 * 1024 * 1024
  var SHRINK_OVER_BYTES = 1.5 * 1024 * 1024
  var QUALITY = 0.85
  var TYPES = ['image/jpeg', 'image/png', 'image/gif']

  // Swiping needs the slider started; its arrows and dots work either way, through Bootstrap's click handling.
  function startSliders(root, outsidePopUps) {
    var Carousel = window.bootstrap && window.bootstrap.Carousel
    if (!Carousel) return
    var sliders = root.querySelectorAll('.post-photos')
    for (var i = 0; i < sliders.length; i++) {
      if (outsidePopUps && sliders[i].closest('.modal')) continue
      if (!Carousel.getInstance(sliders[i])) new Carousel(sliders[i], { interval: false })
    }
  }

  document.addEventListener('shown.bs.modal', function (e) { startSliders(e.target, false) })
  document.addEventListener('DOMContentLoaded', function () { startSliders(document, true) })

  function box(el) { return el.closest('.photo-picker') }

  function say(picker, text) { picker.querySelector('.photo-picker-message').textContent = text || '' }

  function status(picker, text) { picker.querySelector('.photo-picker-status').textContent = text || '' }

  // How many new photos fit: the limit minus the current photos not ticked "Remove".
  function room(picker) {
    var kept = picker.querySelectorAll('.photo-picker-remove:not(:checked)').length
    return Math.max(parseInt(picker.getAttribute('data-max'), 10) - kept, 0)
  }

  function plural(n) { return n + ' more photo' + (n === 1 ? '' : 's') }

  // Calls done(file): a smaller JPEG, or the same file when it's already small or can't be read.
  function shrink(file, done) {
    if (file.type !== 'image/jpeg' || !window.URL || !HTMLCanvasElement.prototype.toBlob) return done(file)
    var url = URL.createObjectURL(file)
    var img = new Image()
    img.onload = function () {
      URL.revokeObjectURL(url)
      var scale = Math.min(1, MAX_SIDE / Math.max(img.naturalWidth, img.naturalHeight))
      if (scale === 1 && file.size <= SHRINK_OVER_BYTES) return done(file)
      var canvas = document.createElement('canvas')
      canvas.width = Math.round(img.naturalWidth * scale)
      canvas.height = Math.round(img.naturalHeight * scale)
      canvas.getContext('2d').drawImage(img, 0, 0, canvas.width, canvas.height)
      canvas.toBlob(function (blob) {
        if (!blob || blob.size >= file.size) return done(file)
        try {
          done(new File([blob], file.name.replace(/\.[^.]*$/, '') + '.jpg', { type: 'image/jpeg' }))
        } catch (err) {
          done(file) // browsers without the File constructor
        }
      }, 'image/jpeg', QUALITY)
    }
    img.onerror = function () { URL.revokeObjectURL(url); done(file) }
    img.src = url
  }

  function showPreviews(picker, files) {
    var previews = picker.querySelector('.photo-picker-previews')
    var old = previews.querySelectorAll('img')
    for (var i = 0; i < old.length; i++) URL.revokeObjectURL(old[i].src)
    previews.innerHTML = ''
    for (var j = 0; j < files.length; j++) {
      var img = document.createElement('img')
      img.alt = ''
      img.src = URL.createObjectURL(files[j])
      previews.appendChild(img)
    }
  }

  function clear(input, picker, message) {
    input.value = ''
    showPreviews(picker, [])
    say(picker, message)
  }

  // The form's submit buttons wait while photos are being shrunk. A <button> without a type is one too.
  function hold(form, waiting) {
    if (!form) return
    var buttons = Array.prototype.filter.call(form.elements, function (el) { return el.type === 'submit' })
    for (var i = 0; i < buttons.length; i++) {
      if (waiting && !buttons[i].disabled) {
        buttons[i].disabled = true
        buttons[i].setAttribute('data-photo-picker-hold', '')
      } else if (!waiting && buttons[i].hasAttribute('data-photo-picker-hold')) {
        buttons[i].disabled = false
        buttons[i].removeAttribute('data-photo-picker-hold')
      }
    }
  }

  // Photos are shrunk one at a time, so a phone holds only one full-size photo in memory. If the person chooses
  // again before that's done, the earlier batch is dropped.
  function filesChosen(input) {
    var picker = box(input)
    var batch = (input.photoPickerBatch || 0) + 1
    input.photoPickerBatch = batch
    hold(input.form, false)
    status(picker, '')
    say(picker, '')
    var files = Array.prototype.slice.call(input.files || [])
    if (!files.length) return showPreviews(picker, [])
    var fits = room(picker)
    if (files.length > fits) {
      return clear(input, picker, fits ? 'You can add ' + plural(fits) + ' to this post.' : 'This post already has the most photos. Tick Remove on one to add another.')
    }
    for (var i = 0; i < files.length; i++) {
      if (TYPES.indexOf(files[i].type) < 0) return clear(input, picker, '"' + files[i].name + '" isn\'t a JPG, PNG or GIF.')
    }
    hold(input.form, true)
    status(picker, 'Preparing photos…')
    var results = []
    var next = function () {
      if (input.photoPickerBatch !== batch) return
      if (results.length < files.length) return shrink(files[results.length], function (result) { results.push(result); next() })
      hold(input.form, false)
      status(picker, '')
      var sent = results
      if (results.some(function (r, k) { return r !== files[k] })) {
        try {
          var transfer = new DataTransfer()
          results.forEach(function (r) { transfer.items.add(r) })
          input.files = transfer.files
        } catch (err) {
          sent = files // browsers that can't replace the chosen files upload the originals
        }
      }
      for (var j = 0; j < sent.length; j++) {
        if (sent[j].size > MAX_BYTES) return clear(input, picker, '"' + sent[j].name + '" is over 5 MB.')
      }
      showPreviews(picker, sent)
    }
    next()
  }

  document.addEventListener('change', function (e) {
    var el = e.target
    if (!el.matches) return
    if (el.matches('.photo-picker-input')) filesChosen(el)
    if (el.matches('.photo-picker-remove')) {
      var picker = box(el)
      var input = picker.querySelector('.photo-picker-input')
      var chosen = input.files ? input.files.length : 0
      var fits = room(picker)
      say(picker, chosen > fits ? 'Too many photos: choose ' + (fits ? 'up to ' + plural(fits) : 'none') + ', or tick Remove on more.' : '')
    }
  })
})()
