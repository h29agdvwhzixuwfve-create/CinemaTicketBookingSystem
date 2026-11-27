import plotly.express as px


def sales_chart(rows):
    figure = px.bar(
        rows, x="Title", y="TicketsSold", color="TicketsSold",
        color_continuous_scale=["#5b0d12", "#e11d2e"],
        labels={"TicketsSold": "Tickets sold", "Title": "Movie"},
    )
    figure.update_layout(template="plotly_dark", height=360, margin=dict(l=10, r=10, t=35, b=10), coloraxis_showscale=False)
    return figure


def revenue_chart(rows):
    figure = px.pie(
        rows, names="Title", values="Revenue", hole=0.55,
        color_discrete_sequence=["#e11d2e", "#ff6b6b", "#8b1e2d", "#f5a3a3", "#7f1d1d"],
    )
    figure.update_layout(template="plotly_dark", height=360, margin=dict(l=10, r=10, t=35, b=10), legend=dict(orientation="h", y=-0.1))
    return figure

