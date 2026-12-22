# The look of the things that are on many pages: the white card and the red button. Change them here, and they
# change everywhere. The green message after saving is in app/views/shared/_notice.html.erb.
module StyleHelper
  CARD = "rounded-2xl bg-white shadow-sm ring-1 ring-slate-900/5".freeze

  RED_BUTTON = "rounded-full bg-red-600 text-white hover:bg-red-700 cursor-pointer".freeze
  BUTTON_SIZES = {
    small: "px-4 py-2 font-semibold",                 # "Søg", "Ny udrykning"
    medium: "px-5 py-2 font-semibold",                # "Rediger"
    submit: "px-5 py-2.5 font-semibold shadow-sm",    # "Gem ændringer" under a form
    large: "mt-1 px-5 py-3 font-bold shadow-sm"       # "Log ind" and the other pages without the sidebar
  }.freeze

  # The classes for a white card. extra is what is special for this one, e.g. card_class("p-6 flex flex-col gap-5").
  def card_class(extra = nil)
    [ CARD, extra ].compact.join(" ")
  end

  # The classes for a red button or link, e.g. button_class(:submit).
  def button_class(size, extra = nil)
    [ RED_BUTTON, BUTTON_SIZES.fetch(size), extra ].compact.join(" ")
  end

  # The red "+ Ny udrykning" link at the top of a list.
  def new_link_to(text, path, extra = nil)
    link_to path, class: button_class(:small, [ "inline-flex items-center gap-1.5", extra ].compact.join(" ")) do
      plus = tag.path(d: "M10 4a1 1 0 0 1 1 1v4h4a1 1 0 1 1 0 2h-4v4a1 1 0 1 1-2 0v-4H5a1 1 0 1 1 0-2h4V5a1 1 0 0 1 1-1Z")
      safe_join([ tag.svg(plus, class: "h-4 w-4", viewBox: "0 0 20 20", fill: "currentColor", aria: { hidden: true }), " ", text ])
    end
  end
end
