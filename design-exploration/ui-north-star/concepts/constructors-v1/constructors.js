const teams = [
  { id: 'ferrari', name: 'Ferrari', points: 342.5, car: 'ferrari-concept.png' },
  { id: 'aston-martin', name: 'Aston Martin', points: 284, car: 'aston-martin-concept.png' },
  { id: 'mclaren', name: 'McLaren', points: 261.5 },
  { id: 'red-bull', name: 'Red Bull', points: 249 },
  { id: 'mercedes', name: 'Mercedes', points: 180 },
  { id: 'alpine', name: 'Alpine', points: 22 },
  { id: 'audi', name: 'Audi', points: 0 },
];

const scroll = document.querySelector('#constructors-list');
const standings = scroll.querySelector('.standings');
const cardTemplate = document.querySelector('#constructor-card');
const placeholder = document.querySelector('#media-placeholder');
const pointsFormat = new Intl.NumberFormat('en', { maximumFractionDigits: 1 });

teams.forEach(({ id, name, points, car }, index) => {
  const entry = cardTemplate.content.firstElementChild.cloneNode(true);
  entry.classList.add(id);
  const title = entry.querySelector('h2');
  title.id = `${id}-name`;
  title.textContent = name;
  entry.querySelector('.card').setAttribute('aria-labelledby', title.id);
  entry.querySelector('.rank').textContent = `P${index + 1}`;
  entry.querySelector('.card-points strong').textContent = pointsFormat.format(points);

  const media = entry.querySelector('.card-media');
  if (car) {
    const image = new Image();
    image.src = `assets/${car}`;
    image.alt = '';
    media.append(image);
  } else {
    media.append(placeholder.content.cloneNode(true));
  }

  const target = entry.querySelector('.card-target');
  target.dataset.preview = name;
  target.setAttribute('aria-label', `View ${name} details`);
  standings.append(entry);
});

const dialog = document.querySelector('dialog');
const previewTitle = document.querySelector('#preview-title');
const previewMessage = document.querySelector('#preview-message');

document.querySelectorAll('[data-preview]').forEach((button) => {
  button.addEventListener('click', () => {
    const name = button.dataset.preview;
    previewTitle.textContent = name;
    previewMessage.textContent = name === 'Refresh standings'
      ? 'This offline preview uses a fixed set of mock standings.'
      : 'This prototype shows the Constructors table. This action opens its destination in GridView.';
    dialog.showModal();
  });
});

document.querySelector('#standings-tab').addEventListener('click', () => {
  scroll.scrollTo({ top: 0 });
});
