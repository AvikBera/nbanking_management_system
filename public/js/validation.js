document.addEventListener("DOMContentLoaded", () => {
  // Confirm high-impact actions (fund transfers, monthly interest batch)
  document.querySelectorAll("form[data-confirm]").forEach((form) => {
    form.addEventListener("submit", (event) => {
      const message = form.getAttribute("data-confirm");
      if (!window.confirm(message)) {
        event.preventDefault();
      }
    });
  });

  // Client-side PIN match check on registration
  const regForm = document.querySelector("form[data-validate-register]");
  if (regForm) {
    regForm.addEventListener("submit", (event) => {
      const pin = regForm.querySelector("#pin").value.trim();
      const confirmPin = regForm.querySelector("#confirm_pin").value.trim();
      if (!/^\d{4,6}$/.test(pin)) {
        event.preventDefault();
        alert("PIN must be 4 to 6 numeric digits.");
      } else if (pin !== confirmPin) {
        event.preventDefault();
        alert("PIN and Confirm PIN do not match.");
      }
    });
  }
});
