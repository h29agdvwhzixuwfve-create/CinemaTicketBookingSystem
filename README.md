# CinemaTicketBookingSystem

A Python + MySQL cinema management dashboard for Rania. The system prevents double-selling a seat and rejects overlapping showtimes while keeping \`EndTime\` derived from \`StartTime + Movies.Duration\`.

## Egyptian Arabic implementation notes

- منع الحجز المكرر بيتعمل على مستوى قاعدة البيانات باستخدام \`UNIQUE (ShowtimeID, SeatNumber)\`، فحتى لو اتنين حاولوا يحجزوا نفس الكرسي في نفس اللحظة، واحد بس هينجح.
- تعارض مواعيد القاعات بيتراجع في triggers، والـ stored procedures بتستخدم transaction وnamed lock لكل قاعة/يوم عشان الجدولة المتزامنة تفضل آمنة.
- وقت النهاية مش متخزن. بيتحسب في الـ views باستخدام مدة الفيلم، وكمان تعديل مدة فيلم بيرفض لو هيعمل تعارض مع عرض موجود.
- كل أرقام الـ dashboard جاية من MySQL queries/views مباشرة، مفيش أرقام ثابتة.

## Requirements

- Python 3.13+
- MySQL Server 8.0+
- Visual Studio Code or another Python editor

## Setup

1. Create a virtual environment and install packages:

   \`py -3.13 -m venv .venv\`
   
   \`.\.venv\Scripts\Activate.ps1\`
   
   \`python -m pip install -r requirements.txt\`

2. Copy \`.env.example\` to \`.env\` and set the MySQL password. Credentials are never hardcoded in Python.

3. In MySQL Workbench, open and run \`database/install.sql\`. The script creates the database, tables, constraints, triggers, procedures, views, and sample data.

4. Start the dashboard:

   \`streamlit run app.py\`

## Database design

The four required entities are \`Movies\`, \`Showtimes\`, \`Customers\`, and \`Tickets\`. \`Tickets\` resolves the customer/showtime many-to-many relationship. Foreign keys use InnoDB referential integrity. The critical unique key is \`Tickets(ShowtimeID, SeatNumber)\`.

\`vw_showtime_schedule\` and \`vw_ticket_details\` calculate \`EndTime\`; no table stores it. \`vw_dashboard_metrics\`, \`vw_movie_catalog\`, \`vw_customer_summary\`, \`vw_ticket_sales_by_movie\`, and \`vw_revenue_by_movie\` power the dashboard and reports.

## Safety and validation

- Parameterized SQL is used in the Python data layer.
- \`sp_book_ticket\` locks the showtime row in a transaction; the unique key is the final concurrency guarantee.
- \`sp_create_showtime\` and \`sp_update_showtime\` use a per-hall/per-day named lock plus trigger validation.
- Consecutive shows are allowed because overlap uses strict \`<\` and \`>\` comparisons.
- Foreign keys prevent invalid customer, movie, showtime, and ticket references.
- Delete operations intentionally respect referential integrity and fail when dependent records exist.

## Critical test checklist

After installation, verify: creating movies/customers/showtimes; successful booking; duplicate-seat rejection; same seat in another showtime; overlap rejection; consecutive show approval; invalid foreign-key rejection; movies with zero showtimes; movies with zero sales; calculated end times; live metric refresh; concurrent booking/scheduling; and duration-update overlap rejection.

## Project structure

- \`app.py\`: Streamlit dashboard
- \`config/db.py\`: connection and transaction helpers
- \`modules/\`: domain-specific MySQL operations
- \`components/\`: sidebar, metric cards, and charts
- \`database/\`: schema, constraints, triggers, procedures, views, sample data, installer

