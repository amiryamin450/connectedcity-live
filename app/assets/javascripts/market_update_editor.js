// Rich text editor for Market Updates: bold, italic, underline and lists, an emoji palette, and a
// counter for the 1,000-character limit. Like the server (StatusUpdate::MAX_VISIBLE_CHARACTERS), it
// counts the text a reader sees, not the formatting.
//
// Bound to the jQuery loaded with this file: the "Post Market Update" form loads a second copy of jQuery
// afterwards, which doesn't have the editor plugin.
window.MarketUpdateEditor = (function ($) {
  var MAX = 1000;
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

  function updateCount($textarea) {
    var length = visibleLength($textarea);
    $textarea.parent().find('.market-update-count')
      .text(length + ' / ' + MAX)
      .toggleClass('text-danger', length > MAX)
      .toggleClass('text-muted', length <= MAX);
  }

  function attach(selector) {
    var $textarea = $(selector);
    if (!$textarea.length || !$.fn.wysihtml5 || editorFor($textarea)) return;

    $textarea.wysihtml5({
      toolbar: {
        'fa': true, 'font-styles': false, 'emphasis': { 'small': false }, 'blockquote': false, 'lists': true,
        'html': false, 'link': false, 'image': false, 'color': false
      }
    });
    var editor = editorFor($textarea);

    var $toggle = $('<button type="button" class="btn btn-sm btn-light" title="Add an emoji">😀</button>');
    var $count = $('<small class="market-update-count text-muted ms-auto"></small>');
    var $palette = $('<div class="market-update-emojis border rounded p-1 mt-1 d-none"></div>');
    $.each(EMOJIS, function (_, emoji) {
      $('<button type="button" class="btn btn-sm btn-link p-1 text-decoration-none"></button>')
        .text(emoji).attr('data-emoji', emoji).appendTo($palette);
    });
    $textarea.parent().append($('<div class="d-flex align-items-center mt-1"></div>').append($toggle, $count), $palette);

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

  // Shows a message under the editor and returns false when the update is empty or too long.
  function check(selector) {
    var $textarea = $(selector);
    var length = visibleLength($textarea);
    var message = isBlank($textarea) ? 'Please write your Market Update.' :
      (length > MAX ? 'Please keep it to ' + MAX + ' characters (it is ' + length + ' now).' : '');
    var $error = $textarea.parent().find('.market-update-error');
    if (!$error.length) { $error = $('<label class="error market-update-error d-block"></label>').appendTo($textarea.parent()); }
    $error.text(message).toggle(message !== '');
    return message === '';
  }

  return { attach: attach, check: check, MAX: MAX };
})(jQuery);
