//! Whether an app accepts a certificate the user installed, told before its connection is answered.
//!
//! Since Android 7 an app trusts only the system's certificates unless its network security config
//! says otherwise, so with the CA in the user store most apps would refuse ours. Trying first costs
//! the app a failed connection per host; Kotlin reads the config from the APK (`UserCaTrust.kt`),
//! and connections that would be refused go through a tunnel from the start.

/// Which hosts an app trusts user certificates for. Android's rule: the exact domain first, then
/// the longest one that covers its subdomains, then the app's base.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct UserCaTrust {
    base: bool,
    domains: Vec<Domain>,
}

#[derive(Clone, Debug, PartialEq, Eq)]
struct Domain {
    name: String,
    subdomains: bool,
    trusts: bool,
}

impl UserCaTrust {
    /// Reads Kotlin's answer: "yes" or "no" for the base, then a word per domain, "+" or "-" and
    /// its name, with "*." in front when its subdomains are meant too. None when it is not known.
    pub fn parse(text: &str) -> Option<Self> {
        let mut words = text.split_ascii_whitespace();
        let base = match words.next()? {
            "yes" => true,
            "no" => false,
            _ => return None,
        };
        let domains = words
            .filter_map(|w| {
                let (trusts, name) = match w.split_at_checked(1)? {
                    ("+", n) => (true, n),
                    ("-", n) => (false, n),
                    _ => return None,
                };
                let bare = name.strip_prefix("*.");
                Some(Domain { name: bare.unwrap_or(name).to_ascii_lowercase(), subdomains: bare.is_some(), trusts })
            })
            .collect();
        Some(Self { base, domains })
    }

    pub fn trusts(&self, host: &str) -> bool {
        let host = host.trim_end_matches('.').to_ascii_lowercase();
        if let Some(d) = self.domains.iter().find(|d| d.name == host) {
            return d.trusts;
        }
        self.domains
            .iter()
            .filter(|d| d.subdomains && host.strip_suffix(&d.name).is_some_and(|rest| rest.ends_with('.')))
            .max_by_key(|d| d.name.len())
            .map_or(self.base, |d| d.trusts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_closest_domain_decides() {
        let t = UserCaTrust::parse("no +*.example.com -pay.example.com -*.in.example.com +one.test").unwrap();
        assert!(t.trusts("example.com"));
        assert!(t.trusts("API.Example.com."));
        assert!(!t.trusts("pay.example.com"));
        // Only that host was named, not its subdomains: the domain above decides.
        assert!(t.trusts("x.pay.example.com"));
        assert!(!t.trusts("a.in.example.com"));
        assert!(!t.trusts("notexample.com"));
        assert!(t.trusts("one.test"));
        assert!(!t.trusts("sub.one.test"));
        assert!(!t.trusts("10.0.0.1"));
    }

    #[test]
    fn an_unknown_answer_is_none() {
        assert_eq!(UserCaTrust::parse(""), None);
        assert_eq!(UserCaTrust::parse("maybe +a.test"), None);
        assert!(UserCaTrust::parse("yes").unwrap().trusts("a.test"));
        assert!(!UserCaTrust::parse("no").unwrap().trusts("a.test"));
    }
}
