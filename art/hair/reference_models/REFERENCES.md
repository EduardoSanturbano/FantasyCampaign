# Reference hairs (Roblox catalog)

Chosen by the user to study how well-made hairs are built. They are detailed and fluffy; for our
game the user wants something LESS fluffy, but the techniques that make them good are worth learning.
Study only (see README.md): measured, never copied.

| Asset ID | Name | User's note |
|---|---|---|
| 132700104935097 | Catboy Anime Cat Ear Halloween Hair in Ash Blonde | |
| 13388773290 | Messy Hair w/ Y2K Punk Cat Beanie (Sky Blue) | |
| 17107484044 | Anime Girl Hairstyle (Blue Pink) | same mesh as 17106982150 (only the colour differs): not measured |
| 77302733250920 | White Anime Cat Hair | |
| 108400620530298 | Black Messy Windy Hair w/ Scarf (Emo Boy Face) | |
| 115731064853500 | White Messy Anime Hair w/ Punk Goggles | the user's favourite ("muito foda") |
| 126335321442619 | Hatsune Miku Headphones [New Version] (by Debi Anime) | sharper, more abrupt shapes |
| 17106982150 | Anime Girl Hairstyle (White) | the one used to teach style B (wavy) |
| 74826411010068 | Cute Girl Pigtails w/ Hairclips & Bows (White) | "beautiful" |
| 88771289734076 | Black Messy Wolfcut w/ Sleepy Cat Face | |
| 97008407638139 | Super Fluffy Loose Cat Ears Hairstyle (White) | |

In Studio they are in `Workspace > HairReference`, one model per hair named `<id>_<name>`, lined
up along X (4 studs apart). They were inserted with `InsertService:LoadAsset(id)` (the MCP
insert_asset tool cannot read catalog items: 404 on metadata). Each holds an Accessory whose
`Handle` (a Part with a SpecialMesh) is what to export (right-click > Export Selection...).
