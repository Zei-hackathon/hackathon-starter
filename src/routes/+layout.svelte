<script lang="ts">
	import '../app.css';

	let { children } = $props();
</script>

<header class="topbar">
	<div class="container bar">
		<a href="/" class="brand"><img src="/logo-zei.svg" alt="Zei" height="30" /> <span class="pill">Hackathon</span></a>
	</div>
</header>

<main class="container page">
	{@render children()}
</main>
