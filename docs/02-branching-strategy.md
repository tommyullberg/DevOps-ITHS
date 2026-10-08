# Branching strategy

## Chosen strategy

I detta projekt arbetar jag med korta grenar (trunk-based development) som förs in i main ofta. Det passar bäst eftersom jag kodar ensam och vill minimera risken för stora merge-konflikter.

## Branch protection

För att skydda huvudgrenen har jag ställt in att alla ändringar måste gå via en pull request. Eftersom jag är ensam är kravet på godkännare (approvals) satt till 0, men regeln fungerar ändå som en sista kvalitetsgrind innan koden slås ihop. Även force pushes är blockerade för att säkerställa att historiken inte raderas av misstag.

## Tagging and versioning

Version v0.1.0 är den första sparade punkten i repot. Den innehåller grundläggande konfiguration som en pull request-mall och codeowners, men ännu ingen applikation. Nollan först indikerar att systemet fortfarande kan ändras fritt. Framtida versionsnummer styrs av mina commit-meddelanden. En 'fix' ökar den sista siffran (patch), en 'feat' ökar mellansiffran (minor), medan en 'docs' inte påverkar versionen alls.
