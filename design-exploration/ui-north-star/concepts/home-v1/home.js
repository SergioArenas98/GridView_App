const dialog = document.querySelector('dialog');
const previewTitle = document.querySelector('#preview-title');
const previewMessage = document.querySelector('#preview-message');

document.querySelectorAll('[data-preview]').forEach((button) => {
  button.addEventListener('click', () => {
    const name = button.dataset.preview;
    previewTitle.textContent = name;
    previewMessage.textContent = name === 'Refresh Home'
      ? 'This offline preview uses a fixed mock weekend.'
      : 'This destination opens from Home in GridView. The offline preview covers the Home screen.';
    dialog.showModal();
  });
});

document.querySelector('#home-tab').addEventListener('click', () => {
  document.querySelector('.scroll').scrollTo({ top: 0 });
});
