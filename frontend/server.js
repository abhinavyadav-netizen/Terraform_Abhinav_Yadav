const express = require("express");
const path = require("path");

const app = express();
const PORT = process.env.PORT || 3000;
// where the Flask backend is running
const BACKEND_URL = process.env.BACKEND_URL || "http://localhost:5000";

app.use(express.urlencoded({ extended: true }));
app.use("/static", express.static(path.join(__dirname, "public")));

function escapeHtml(text) {
  return String(text).replace(/[&<>"']/g, (c) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  }[c]));
}

function page({ message = "", error = "", name = "", email = "" } = {}) {
  return `<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Student Form</title>
  <link rel="stylesheet" href="/static/style.css">
</head>
<body>
  <div class="card">
    <h1>Student Form</h1>
    ${message ? `<p class="success">${escapeHtml(message)}</p>` : ""}
    ${error ? `<p class="error">${escapeHtml(error)}</p>` : ""}
    <form method="POST" action="/">
      <label for="name">Name</label>
      <input type="text" id="name" name="name" value="${escapeHtml(name)}">
      <label for="email">Email</label>
      <input type="email" id="email" name="email" value="${escapeHtml(email)}">
      <button type="submit">Submit</button>
    </form>
    <p class="note">Backend: ${escapeHtml(BACKEND_URL)}</p>
  </div>
</body>
</html>`;
}

app.get("/", (req, res) => {
  res.send(page());
});

app.post("/", async (req, res) => {
  const name = (req.body.name || "").trim();
  const email = (req.body.email || "").trim();

  try {
    // send the form data to the Flask backend
    const response = await fetch(`${BACKEND_URL}/submit`, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({ name, email }),
    });
    const result = await response.json();

    if (response.ok) {
      res.send(page({ message: result.message }));
    } else {
      res.send(page({ error: result.message, name, email }));
    }
  } catch (err) {
    res.send(page({ error: `Could not reach backend: ${err.message}`, name, email }));
  }
});

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Express frontend running on port ${PORT}, backend = ${BACKEND_URL}`);
});
