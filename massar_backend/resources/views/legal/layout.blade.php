<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title') — Massar</title>
    <style>
        :root { color-scheme: light dark; }
        body { font-family: system-ui, -apple-system, "Segoe UI", Roboto, "Noto Sans Arabic", sans-serif;
               line-height: 1.65; margin: 0; padding: 24px 16px 64px; background: #f5f5f5; color: #1e1e1e; }
        @media (prefers-color-scheme: dark) { body { background: #1b1b1b; color: #eee; } a { color: #e9cf88; } }
        main { max-width: 760px; margin: 0 auto; }
        section { margin: 0 0 40px; }
        h1 { font-size: 1.7rem; margin: 0 0 4px; }
        h2 { font-size: 1.15rem; margin: 26px 0 6px; }
        .meta { opacity: .65; font-size: .9rem; margin-bottom: 18px; }
        .rtl { direction: rtl; text-align: right; border-top: 1px solid rgba(128,128,128,.35); padding-top: 32px; }
        ul, ol { padding-inline-start: 22px; }
    </style>
</head>
<body>
<main>
    @yield('content')
</main>
</body>
</html>
