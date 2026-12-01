const list = document.querySelector('#drivers-list');
const dialog = document.querySelector('dialog');
const previewTitle = document.querySelector('#preview-title');
const previewMessage = document.querySelector('#preview-message');

document.querySelectorAll('[data-preview]').forEach((button) => {
  button.addEventListener('click', () => {
    const name = button.dataset.preview;
    previewTitle.textContent = name;
    previewMessage.textContent = name === 'Refresh standings'
      ? 'This offline preview uses a fixed set of mock standings.'
      : 'This prototype shows the Drivers table. This action opens its destination in GridView.';
    dialog.showModal();
  });
});

document.querySelector('#standings-tab').addEventListener('click', () => {
  list.scrollTo({ top: 0 });
});
