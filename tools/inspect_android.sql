SELECT u.email, o.title, o.category, length(o.image) AS bytes,
       hex(substr(o.image, 1, 4)) AS start
FROM outfits o JOIN users u ON u.id = o.user_id;