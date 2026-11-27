import streamlit as st


def render_sidebar() -> str:
    with st.sidebar:
        st.markdown("<div class='brand'>🎬 <span>CINÉRANIA</span></div>", unsafe_allow_html=True)
        st.caption("Cinema operations dashboard")
        st.divider()
        return st.radio(
            "Navigation",
            ["Overview", "Movies", "Showtimes", "Customers", "Tickets", "Reports & Analytics"],
            label_visibility="collapsed",
        )

