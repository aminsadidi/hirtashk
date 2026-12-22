// A bad network between the phone and a local server: random delay per chunk, cut lines, frozen lines.
// node tools/loadtest/flaky_net.mjs LISTEN_PORT SERVER_PORT [MEAN_SECONDS_UNTIL_TROUBLE]
import net from "node:net";
const [listen, target, mean = "4"] = process.argv.slice(2);
const count = { lines: 0, cut: 0, frozen: 0 };
net.createServer((a) => {
  count.lines++;
  const b = net.connect(Number(target), "127.0.0.1");
  let frozen = false;
  const end = () => { a.destroy(); b.destroy(); };
  for (const [from, to] of [[a, b], [b, a]]) {
    let last = 0; // keep the order of chunks, as TCP does
    from.on("data", (d) => {
      if (frozen) return;
      last = Math.max(Date.now() + Math.random() * 250, last);
      setTimeout(() => !frozen && to.writable && to.write(d), last - Date.now());
    });
    from.on("error", end);
    from.on("close", end);
  }
  setTimeout(() => {
    if (a.destroyed) return;
    if (Math.random() < 0.7) { count.cut++; end(); } // the line is cut: both sides see it
    else { count.frozen++; frozen = true; setTimeout(end, 15000); } // half open: nobody is told for a while
  }, (0.3 - Math.log(1 - Math.random())) * Number(mean) * 1000).unref();
}).listen(Number(listen), "127.0.0.1");
process.on("SIGTERM", () => { console.log("FLAKY", JSON.stringify(count)); process.exit(0); });
