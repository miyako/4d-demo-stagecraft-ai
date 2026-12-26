// Development aid of "Scripts/evidence.sh look": writes an error with its call chain.
cs.Evidence.me.lines.push("ERROR "+Last errors.extract("message").join(" / ")+" @ "+Call chain.slice(1; 5).map(Formula(String($1.value.name)+":"+String($1.value.line))).join(" < "))
