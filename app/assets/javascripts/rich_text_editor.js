// Rich text editor for Market Updates, News, Blogs and housing: bold, italic, underline and lists, an emoji palette,
// and a counter for the form's character limit. Like the server (RichTextContent), it counts the text a reader
// sees, not the formatting.
//
// Bound to the jQuery loaded with this file: the "Post Market Update" form loads a second copy of jQuery
// afterwards, which doesn't have the editor plugin.
window.RichTextEditor = (function ($) {
  var EMOJIS = ['😀', '😁', '😂', '😊', '😍', '😎', '🤩', '🥳', '👍', '👏', '🙌', '🙏', '💪', '❤️', '🔥', '⭐',
                '✨', '🎉', '🎁', '📣', '📅', '📍', '🛍️', '🛒', '🍕', '🍔', '☕', '🍷', '🍰', '🌮', '🌱', '🌸',
                '☀️', '❄️', '🏙️', '🏠', '🚗', '🎵', '📷', '💡', '✅'];

  function editorFor($textarea) {
    var instance = $textarea.data('wysihtml5');
    return instance && instance.editor;
  }

  function visibleLength($textarea) {
    var editor = editorFor($textarea);
    var text = editor ? (editor.composer.element.textContent || '') : $('<div>').html($textarea.val()).text();
    return Array.from(text.replace(/[​﻿]/g, '')).length;
  }

  function isBlank($textarea) {
    var editor = editorFor($textarea);
    var text = editor ? (editor.composer.element.textContent || '') : $textarea.val();
    return text.replace(/[\s​﻿]/g, '') === '';
  }

  function format(number) {
    return number.toLocaleString('en-US');
  }

  function updateCount($textarea) {
    var max = $textarea.data('rich-text-max');
    var length = visibleLength($textarea);
    $textarea.parent().find('.rich-text-count')
      .text(format(length) + ' / ' + format(max))
      .toggleClass('text-danger', length > max)
      .toggleClass('text-muted', length <= max);
    // A message the form's check put up follows what's typed; post_forms.js checks again on a change. The server's
    // messages stay: it can refuse a text for reasons only it sees.
    if ($textarea.parent().find('.post-form-message').length) $textarea[0].dispatchEvent(new Event('change', { bubbles: true }));
  }

  // options.max: the most characters a reader may see. options.name: what the text is called in messages,
  // e.g. "Market Update". options.optional: the text may stay empty. options.emojis: false leaves the palette out.
  // options.links: with a button for links.
  function attach(selector, options) {
    var $textarea = $(selector);
    if (!$textarea.length || !$.fn.wysihtml5 || editorFor($textarea)) return;

    $textarea.data('rich-text-max', options.max).data('rich-text-name', options.name).data('rich-text-optional', options.optional);
    // For the form's check before sending (post_forms.js). The editor hides the text box, and hidden boxes aren't
    // checked unless they say so.
    $textarea.attr({ 'data-check-hidden': '', 'data-rule-richtext': 'true', 'data-msg-required': emptyMessage($textarea) });
    $textarea.wysihtml5({
      toolbar: {
        'fa': true, 'font-styles': false, 'emphasis': { 'small': false }, 'blockquote': false, 'lists': true,
        'html': false, 'link': options.links === true, 'image': false, 'color': false
      }
    });
    if (options.links) prepareLinks($textarea);
    var editor = editorFor($textarea);

    var $toggle = $('<button type="button" class="btn btn-sm btn-light rich-text-emoji-toggle" title="Add an emoji">😀</button>');
    var $count = $('<small class="rich-text-count text-muted ms-auto"></small>');
    var $palette = $('<div class="rich-text-emojis border rounded p-1 mt-1 d-none"></div>');
    $.each(EMOJIS, function (_, emoji) {
      $('<button type="button" class="btn btn-sm btn-link p-1 text-decoration-none"></button>')
        .text(emoji).attr('data-emoji', emoji).appendTo($palette);
    });
    var withEmojis = options.emojis !== false;
    $textarea.parent().append($('<div class="d-flex align-items-center mt-1"></div>').append(withEmojis && $toggle, $count), withEmojis && $palette);

    $toggle.on('click', function () { $palette.toggleClass('d-none'); });
    $palette.on('click', 'button', function () {
      editor.focus();
      editor.composer.commands.exec('insertHTML', $(this).attr('data-emoji'));
      updateCount($textarea);
    });

    // The editor replaces its typing area while loading, so instead of listening to it, the counter
    // re-checks the length twice a second.
    updateCount($textarea);
    setInterval(function () { updateCount($textarea); }, 500);
  }

  // The link button and its window. The editor only keeps links that start with http:// or https://, so an address
  // without it gets one.
  function prepareLinks($textarea) {
    var $window = $textarea.parent().find('.bootstrap-wysihtml5-insert-link-modal');
    var box = $window.find('.bootstrap-wysihtml5-insert-link-url').attr({ value: '', placeholder: 'www.example.com' })[0];
    var $link = $textarea.parent().find('[data-wysihtml5-command="createLink"]').text('Link'); // its icon isn't part of the site's set
    $window.find('.modal-header').addClass('flex-row-reverse');
    $window.find('[type=checkbox]').addClass('me-2');
    // The "x" is made for an older Bootstrap. And a click beside the window closes it without the editor noticing: the
    // next click on "Link" would do nothing.
    var $close = $window.find('.close').attr('data-wysihtml5-dialog-action', 'cancel');
    $window.on('hidden.bs.modal', function () {
      if ($link.hasClass('wysihtml5-command-dialog-opened')) $close[0].click();
    });

    function complete(e) {
      var saves = e.type === 'click' ? $(e.target).closest('[data-wysihtml5-dialog-action="save"]').length : e.key === 'Enter';
      if (!saves) return;
      box.value = box.value.trim();
      if (!box.value) {
        e.preventDefault();
        e.stopPropagation();
        box.focus();
      } else if (!/^https?:\/\//i.test(box.value)) {
        box.value = 'https://' + box.value;
      }
    }
    // "true": before the editor's own listeners take the address
    $window[0].addEventListener('click', complete, true);
    $window[0].addEventListener('keydown', complete, true);
  }

  function emptyMessage($textarea) {
    return 'Please write your ' + $textarea.data('rich-text-name') + '.';
  }

  // What's wrong with the text, in words for the form to show: it's empty or too long. '' when it's fine.
  function problem(selector) {
    var $textarea = $(selector);
    var max = $textarea.data('rich-text-max');
    var length = visibleLength($textarea);
    if (isBlank($textarea)) return $textarea.data('rich-text-optional') ? '' : emptyMessage($textarea);
    return length > max ? 'Please keep it to ' + format(max) + ' characters (it is ' + format(length) + ' now).' : '';
  }

  return { attach: attach, problem: problem };
})(jQuery);
