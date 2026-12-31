# Abyssal-Linux</br><img width="87" height="87" alt="abyssal" src="https://github.com/user-attachments/assets/4c4e71fd-025a-4a45-a34e-3f21241b6217" />

The official repository for Abyssal Linux.</br>
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg"
     xmlns:xlink="http://www.w3.org/1999/xlink"
     width="87" height="87"
     viewBox="25 860 87 87"
     role="img"
     aria-labelledby="title description">
  <title id="title">ABL OS icon</title>
  <desc id="description">A curved triangular ABL mark with a light blue to purple vertical gradient, cyan outline, and cyan glow.</desc>

  <defs>
    <linearGradient id="abl-gradient"
                    x1="0.5" y1="0"
                    x2="0.5" y2="1"
                    gradientUnits="objectBoundingBox">
      <stop offset="0" stop-color="#AFD7FF" stop-opacity="1"/>
      <stop offset="1" stop-color="#AF00FF" stop-opacity="1"/>
    </linearGradient>

    <filter id="abl-cyan-glow"
            x="-0.5" y="-0.5" width="2" height="2"
            filterUnits="objectBoundingBox"
            color-interpolation-filters="sRGB">
      <feGaussianBlur in="SourceAlpha" stdDeviation="4" result="blur"/>

      <!-- Four cyan drop-shadow directions -->
      <feOffset in="blur" dx="1" dy="-1" result="drop-offset-1"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="drop-color-1"/>
      <feComposite in="drop-color-1" in2="drop-offset-1" operator="in" result="drop-shadow-1"/>

      <feOffset in="blur" dx="-1" dy="1" result="drop-offset-2"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="drop-color-2"/>
      <feComposite in="drop-color-2" in2="drop-offset-2" operator="in" result="drop-shadow-2"/>

      <feOffset in="blur" dx="-1" dy="-1" result="drop-offset-3"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="drop-color-3"/>
      <feComposite in="drop-color-3" in2="drop-offset-3" operator="in" result="drop-shadow-3"/>

      <feOffset in="blur" dx="1" dy="1" result="drop-offset-4"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="drop-color-4"/>
      <feComposite in="drop-color-4" in2="drop-offset-4" operator="in" result="drop-shadow-4"/>

      <!-- Four matching inner-shadow directions -->
      <feComposite in="SourceAlpha" in2="drop-offset-1" operator="out" result="inner-alpha-1"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="inner-color-1"/>
      <feComposite in="inner-color-1" in2="inner-alpha-1" operator="in" result="inner-shadow-1"/>

      <feComposite in="SourceAlpha" in2="drop-offset-2" operator="out" result="inner-alpha-2"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="inner-color-2"/>
      <feComposite in="inner-color-2" in2="inner-alpha-2" operator="in" result="inner-shadow-2"/>

      <feComposite in="SourceAlpha" in2="drop-offset-3" operator="out" result="inner-alpha-3"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="inner-color-3"/>
      <feComposite in="inner-color-3" in2="inner-alpha-3" operator="in" result="inner-shadow-3"/>

      <feComposite in="SourceAlpha" in2="drop-offset-4" operator="out" result="inner-alpha-4"/>
      <feFlood flood-color="#7AE6E6" flood-opacity="1" result="inner-color-4"/>
      <feComposite in="inner-color-4" in2="inner-alpha-4" operator="in" result="inner-shadow-4"/>

      <feMerge>
        <feMergeNode in="drop-shadow-1"/>
        <feMergeNode in="drop-shadow-2"/>
        <feMergeNode in="drop-shadow-3"/>
        <feMergeNode in="drop-shadow-4"/>
        <feMergeNode in="SourceGraphic"/>
        <feMergeNode in="inner-shadow-1"/>
        <feMergeNode in="inner-shadow-2"/>
        <feMergeNode in="inner-shadow-3"/>
        <feMergeNode in="inner-shadow-4"/>
      </feMerge>
    </filter>
  </defs>

  <path d="M 28,938
           L 68.03103637695312,869
           L 108.00006103515625,937.892822265625
           C 108.00006103515625,937.892822265625
             83.24468994140625,914.7900390625
             67.8580322265625,914.8291015625
           C 52.471221923828125,914.8680419921875
             28,938
             28,938
           Z"
        fill="url(#abl-gradient)"
        stroke="#7AE6E6"
        stroke-width="1"
        stroke-linejoin="round"
        filter="url(#abl-cyan-glow)"/>
</svg>
