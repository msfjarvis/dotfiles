{ port, tailnetDomain }:
{
  server = {
    host = "localhost";
    inherit port;
  };
  # Refresh every 30 minutes
  branding = {
    logo-url = "https://msfjarvis.dev/favicon.ico";
    favicon-url = "https://msfjarvis.dev/favicon.ico";
    custom-footer = "<script>if (pageData.slug === 'home')setTimeout(() => location.reload(), 60 * 1000 * 30);</script>";
  };
  theme = {
    background-color = "240 21 15";
    contrast-multiplier = 1.2;
    primary-color = "217 92 83";
    positive-color = "115 54 76";
    negative-color = "347 70 65";
  };
  pages = [
    {
      name = "Home";
      columns = [
        {
          size = "small";
          widgets = [
            {
              type = "clock";
              hour-format = "12h";
              timezones = [
                {
                  timezone = "Asia/Tokyo";
                  label = "JST";
                }
                {
                  timezone = "Europe/London";
                  label = "UTC";
                }
                {
                  timezone = "America/Los_Angeles";
                  label = "Rot sellers";
                }
              ];
            }
            {
              type = "weather";
              location = "Ghaziabad, India";
            }
            {
              type = "releases";
              cache = "15m";
              repositories = [
                "thunderbird/thunderbird-android"
                "UweTrottmann/SeriesGuide"
                "JetBrains/Kotlin"
                "Kotlin/kotlinx.serialization"
                "Kotlin/kotlinx.coroutines"
                "tailscale/tailscale"
              ];
            }
          ];
        }
        {
          size = "full";
          widgets = [
            {
              type = "split-column";
              widgets = [
                {
                  type = "bookmarks";
                  groups = [
                    {
                      title = "Navigator";
                      links = [
                        {
                          title = "Bookmarks";
                          url = "https://later.msfjarvis.dev";
                        }
                        {
                          title = "RSS reader";
                          url = "https://read.msfjarvis.dev";
                        }
                      ];
                    }
                    {
                      "title" = "Entertainment";
                      "links" = [
                        {
                          "title" = "Disney+";
                          "url" = "https://hotstar.com/";
                        }
                        {
                          "title" = "YouTube";
                          "url" = "https://www.youtube.com/";
                        }
                        {
                          "title" = "Prime Video";
                          "url" = "https://www.primevideo.com/";
                        }
                      ];
                    }
                  ];
                }
                {
                  type = "hacker-news";
                  sort-by = "top";
                }
              ];
            }
            {
              type = "videos";
              cache = "15m";
              channels = [
                # Big A Clips
                "UCdBXOyqr8cDshsp7kcKDAkg"
                # Cheese Sculptor
                "UC9Y5-WWYvn16YPO5XW7Nggg"
                # Daily Geega
                "UCNEl_8oA7qCFd1zgrnjjHtA"
                # Geega
                "UCUERxnZSjCq-G7OfYL7Nukg"
                # H and Mr. H
                "UC4_thIY2puJtQdc0vf8nxhQ"
                # Hologatari
                "UCEBVn6em4yXPL8X_tJHAgBA"
                # Rabbit Hole
                "UCdwths-Q8lcuF7wJwVWsC9g"
              ];
            }
            {
              type = "split-column";
              widgets = [
                {
                  type = "custom-api";
                  title = "Steam Discounts";
                  cache = "12h";
                  url = "https://store.steampowered.com/api/featuredcategories?cc=us";
                  template = ''
                    <ul class="list list-gap-10 collapsible-container" data-collapse-after="5">
                    {{ range .JSON.Array "specials.items" }}
                      <li>
                        <a class="size-h4 color-highlight block text-truncate" href="https://store.steampowered.com/app/{{ .Int "id" }}/">{{ .String "name" }}</a>
                        <ul class="list-horizontal-text">
                          <li>{{ div (.Int "final_price" | toFloat) 100 | printf "$%.2f" }}</li>
                          {{ $discount := .Int "discount_percent" }}
                          <li{{ if ge $discount 40 }} class="color-positive"{{ end }}>{{ $discount }}% off</li>
                        </ul>
                      </li>
                    {{ end }}
                    </ul>
                  '';
                }
                {
                  type = "custom-api";
                  title = "Useless Fact";
                  cache = "12h";
                  url = "https://uselessfacts.jsph.pl/api/v2/facts/random";
                  template = ''<p class="size-h4 color-paragraph">{{ .JSON.String "text" }}</p>'';
                }
              ];
            }
          ];
        }
        {
          size = "small";
          widgets = [
            { type = "calendar"; }
            {
              type = "to-do";
            }
            {
              type = "markets";
              cache = "1m";
              collapse-after = 10;
              markets = [
                {
                  symbol = "NET";
                  name = "Cloudflare";
                }
                {
                  symbol = "NSE.BO";
                  name = "National Stock Exchange";
                }
                {
                  symbol = "BSE.NS";
                  name = "BSE";
                }
                {
                  symbol = "JIOFIN.BO";
                  name = "Jio Finance";
                }
                {
                  symbol = "JPL.BO";
                  name = "Jio Platforms";
                }
                {
                  symbol = "TATACAP.BO";
                  name = "Tata Capital";
                }
                {
                  symbol = "TATAPOWER.BO";
                  name = "Tata Power";
                }
                {
                  symbol = "TATASTEEL.BO";
                  name = "Tata Steel";
                }
              ];
            }
          ];
        }
      ];
    }
    {
      name = "Services";
      columns = [
        {
          size = "full";
          widgets = [
            {
              type = "monitor";
              cache = "1m";
              title = "Services";
              sites = [
                {
                  title = "Actual Budget";
                  url = "https://money.msfjarvis.dev";
                  icon = "si:actualbudget";
                }
                {
                  title = "Attic cache";
                  url = "https://nix-cache.${tailnetDomain}";
                  icon = "si:dask";
                }
                {
                  title = "Git mirror";
                  url = "https://git.msfjarvis.dev";
                  icon = "si:gitea";
                }
                {
                  title = "Grafana";
                  url = "https://grafana.msfjarvis.dev";
                  icon = "si:grafana";
                }
                {
                  title = "Private file share";
                  url = "https://wailord.${tailnetDomain}";
                  icon = "si:files";
                }
                {
                  title = "Public file share";
                  url = "https://til.msfjarvis.dev";
                  icon = "si:files";
                }
                {
                  title = "Prometheus (matara)";
                  url = "https://prom-matara.${tailnetDomain}";
                  icon = "si:prometheus";
                }
                {
                  title = "Prometheus (melody)";
                  url = "https://prom-melody.${tailnetDomain}";
                  icon = "si:prometheus";
                }
                {
                  title = "Prometheus (wailord)";
                  url = "https://prom-wailord.${tailnetDomain}";
                  icon = "si:prometheus";
                }
                {
                  title = "QBittorrent";
                  url = "https://matara.${tailnetDomain}";
                  icon = "si:qbittorrent";
                }
                {
                  title = "RSS reader";
                  url = "https://read.msfjarvis.dev";
                  icon = "si:rss";
                }
                {
                  title = "Vaultwarden";
                  url = "https://vault.msfjarvis.dev";
                  icon = "si:vaultwarden";
                }
              ];
            }
            {
              type = "html";
              source = ''<img src="https://til.msfjarvis.dev/main.svg" />'';
            }
            {
              type = "html";
              source = ''<img src="https://til.msfjarvis.dev/network.svg" />'';
            }
          ];
        }
      ];
    }
  ];
}
