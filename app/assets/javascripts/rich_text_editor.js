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
        'html': false, 'link': false, 'image': false, 'color': false
      }
    });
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
