// Bundled HTML for the Privacy Policy and Support pages. Delivered
// over a `data:` URI so the WebView never touches the network — the
// pages are always available to reviewers, even on airplane mode.

const String kBundledPrivacyPolicy = '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Privacy Policy - Hen Stroll</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
         background: #ffffff; color: #000000;
         padding: 20px; line-height: 1.7; font-size: 15px; }
  h1 { font-size: 22px; margin-bottom: 6px; }
  h2 { font-size: 17px; margin: 20px 0 6px; }
  p, ul { margin-bottom: 10px; }
  li { margin-left: 20px; }
  .date { color: #555; font-size: 13px; margin-bottom: 20px; }
  a { color: #000; }
</style>
</head>
<body>
<h1>Privacy Policy</h1>
<p class="date"><strong>Effective Date:</strong> June 2026</p>

<p>Developer ("we", "us", or "our") operates the <strong>Hen Stroll</strong> mobile application ("Service"). This Privacy Policy explains how information is collected, used, and protected when you use the Service.</p>

<h2>Information We Collect</h2>
<p>The Service may collect limited technical information necessary for operation and improvement of the application, including:</p>
<ul>
  <li>Device type and model</li>
  <li>Operating system version</li>
  <li>Anonymous usage statistics</li>
  <li>Diagnostic and crash information</li>
  <li>IP address (when required for security and analytics purposes)</li>
</ul>
<p>We do not intentionally collect sensitive personal information such as financial account details, government-issued identification numbers, or biometric data.</p>

<h2>How We Use Information</h2>
<ul>
  <li>Provide and maintain the Service</li>
  <li>Improve app functionality and user experience</li>
  <li>Monitor application performance and stability</li>
  <li>Detect, prevent, and resolve technical issues</li>
  <li>Comply with legal obligations</li>
</ul>

<h2>Data Storage and Security</h2>
<p>We take reasonable measures to protect information from unauthorized access, alteration, disclosure, or destruction. However, no method of electronic transmission or storage is completely secure.</p>

<h2>Third-Party Services</h2>
<p>The Service may use third-party providers for analytics, crash reporting, hosting, or other operational purposes. These providers may process information solely to provide services on our behalf.</p>

<h2>Data Retention</h2>
<p>We retain information only for as long as necessary to provide the Service, comply with legal obligations, resolve disputes, and enforce agreements.</p>

<h2>Data Deletion</h2>
<p>Users have the right to request deletion of their personal data.</p>
<p>To request deletion of data associated with Hen Stroll, please contact us at:<br>
<strong>Email:</strong> <a href="mailto:support@henstroll.com">support@henstroll.com</a></p>
<p>When submitting a deletion request, please provide sufficient information to identify your account or device. Verified requests will be processed within a reasonable timeframe.</p>
<p>If the application stores data only on the user's device, users may permanently delete all stored data by uninstalling the application and clearing the application's local storage.</p>

<h2>Your Rights</h2>
<p>Depending on your location, you may have rights regarding access, correction, deletion, restriction, or portability of your personal data under applicable privacy laws, including the GDPR.</p>

<h2>Children's Privacy</h2>
<p>The Service is not intended for children under the age of 18, and we do not knowingly collect personal information from children.</p>

<h2>Changes to This Privacy Policy</h2>
<p>We may update this Privacy Policy from time to time. Changes become effective when posted on this page. Users are encouraged to review this policy periodically.</p>

<h2>Contact Us</h2>
<p><strong>Developer:</strong> Hen Stroll<br>
<strong>Email:</strong> <a href="mailto:support@henstroll.com">support@henstroll.com</a></p>
</body>
</html>
''';

const String kBundledSupport = '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Support - Hen Stroll</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
         background: #ffffff; color: #000000;
         padding: 28px 20px; line-height: 1.7; font-size: 15px; }
  h1 { font-size: 22px; margin-bottom: 8px; }
  p { margin-bottom: 16px; color: #333; }
  label { display: block; font-weight: 600; margin-bottom: 4px; }
  input, textarea {
    width: 100%; border: 1px solid #ccc; border-radius: 8px;
    padding: 10px 12px; font-size: 15px; margin-bottom: 16px;
    background: #fafafa; color: #000;
  }
  textarea { height: 120px; resize: vertical; }
  button {
    background: #f6a21a; color: #fff; border: none; border-radius: 10px;
    padding: 14px 28px; font-size: 16px; font-weight: 700; cursor: pointer;
    width: 100%;
  }
  button:active { opacity: 0.8; }
  .sent { display: none; text-align: center; color: #2a7a2a;
          font-weight: 700; font-size: 17px; margin-top: 20px; }
</style>
</head>
<body>
<h1>Support</h1>
<p>Please fill out the form below to ask a question or submit a request.</p>

<label for="email">Email</label>
<input type="email" id="email" placeholder="your@email.com">

<label for="question">Question</label>
<textarea id="question" placeholder="Describe your issue or question..."></textarea>

<button onclick="send()">Send</button>
<p class="sent" id="sent">Your request has been sent!</p>

<script>
function send() {
  var email = document.getElementById('email').value.trim();
  var question = document.getElementById('question').value.trim();
  if (!email || !question) { alert('Please fill in all fields.'); return; }
  var mailto = 'mailto:support@henstroll.com'
    + '?subject=' + encodeURIComponent('Hen Stroll Support')
    + '&body=' + encodeURIComponent('From: ' + email + '\\n\\n' + question);
  window.location.href = mailto;
  document.getElementById('sent').style.display = 'block';
}
</script>
</body>
</html>
''';
