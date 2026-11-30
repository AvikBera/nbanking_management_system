document.addEventListener("DOMContentLoaded", () => {
  const form = document.getElementById("emiForm");
  const box = document.getElementById("emiBox");
  const output = document.getElementById("emiValue");
  if (!form || !box || !output) return;

  const updatePreview = () => {
    const p = Number(form.querySelector("#principal").value);
    const r = Number(form.querySelector("#annual_rate").value);
    const n = parseInt(form.querySelector("#months").value, 10);

    if (p > 0 && r >= 0 && n > 0) {
      const monthlyRate = r / 1200;
      const emi =
        monthlyRate === 0
          ? p / n
          : (p * monthlyRate * Math.pow(1 + monthlyRate, n)) /
            (Math.pow(1 + monthlyRate, n) - 1);

      box.style.display = "flex";
      output.textContent =
        "₹" +
        emi.toLocaleString("en-IN", {
          minimumFractionDigits: 2,
          maximumFractionDigits: 2,
        }) +
        " / month";
    }
  };

  form.querySelectorAll("input").forEach((el) => {
    el.addEventListener("input", updatePreview);
  });
});
