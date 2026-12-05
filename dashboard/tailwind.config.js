/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  theme: {
    extend: {
      colors: {
        brand: {
          50: "#eef6ff",
          100: "#d9ebff",
          600: "#14539a",
          700: "#0f3f76",
          900: "#0a294d",
        },
      },
    },
  },
  plugins: [],
};
