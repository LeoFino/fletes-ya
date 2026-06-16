/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,jsx,ts,tsx}",
  ],
  theme: {
    extend: {
      fontFamily: {
        syne: ['Syne', 'sans-serif'],
        dm: ['DM Sans', 'sans-serif'],
      },
      colors: {
        brand: {
          amber:  '#E8A93A',
          dark:   '#0f1117',
          card:   '#1a1d26',
          muted:  '#9a9890',
          faint:  '#6b6a65',
        },
      },
    },
  },
  plugins: [],
}
