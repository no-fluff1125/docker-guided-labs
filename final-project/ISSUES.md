# Open issues

### Get it working

| Issue | From | What they wrote |
|---|---|---|
| I1 | Support | "The start page opens, but there are no notes on it. The browser shows error 502." |
| I2 | Night shift | "When the server restarts, the API is always down. We start it by hand a second time, and then it works." |
| I3 | Database team | "The migration job fails. It can't find the database, although the app uses the same settings file and finds it." (Run `./migrate.sh`.) |
| I4 | Product owner | "The start page says *development*. This is what our customers see! We wrote `production` into `app.env` weeks ago." |
| I5 | Customer | "The link *Download a sample* gives me an error instead of the file `sample-notes.tar.gz`." |
| I6 | Support | "The help page is broken. The developers say that the text is in the image, and they've checked it twice." |

### Keep it running

| Issue | From | What they wrote |
|---|---|---|
| I7 | Operations | "Every deployment hangs for ten seconds when the old API stops." |
| I8 | Support | "Searching fails now and then, always after a busy period. But the API container has never restarted, and it looks healthy." |
| I9 | Operations | "The container `announce` restarts all the time. It should tell the team about a new version exactly once after each deployment." |
| I10 | Finance | "Why does every version of your API take up 1.8 GB of storage?" |
| I11 | Finance | "Last year's version, `labfinal-old:1`, still uses disk space, and nobody needs it any more. Docker refuses to delete it. Please don't just use force. We tried that with another version, and didn't get any space back." |
| I12 | Monitoring | "Your script `api-pid.sh` says that the API is program number 1 on the server. That can't be right. We need its real number, also after the next deployment." |

### Make it safe

| Issue | From | What they wrote |
|---|---|---|
| I13 | Security | "We scanned the server. Your database answers on its network address." |
| I14 | Security | "We got the database password without opening a single file of your project." |
| I15 | Security | "Suppose someone breaks into the web server. What stops them from talking to the database?" |
| I16 | Security | "Your API runs as root. Please change that. The export must still work." |
| I17 | Security | "And what else could they do in the web server? It can change its own files, and it has more rights than it needs." |
| I18 | Team lead | "A new colleague needs to run containers on this server, also when they aren't logged in. But they mustn't be able to become administrator. Their user name is `labrootless`." |
