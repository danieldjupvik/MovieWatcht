import SwiftUI

struct BrowseView: View {
    let region: String
    @Environment(\.windowHeader) private var layout
    @State private var editor: BrowseFilterMenu.Editor?
    @State private var inspecting = false
    @State private var showingFilters = false
    @State private var pickerHeight: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var kind = FeaturedTitle.Kind.movie
    @State private var films = BrowseSelection(category: .weeklyMovies)
    @State private var shows = BrowseSelection(category: .weeklyTV)
    @State private var tvWarmup = TVWarmup(feed: TrendingMovies(for: .init(category: .weeklyTV)))

    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.locale) private var locale

    var body: some View {
        let current = kind == .movie ? $films : $shows
        let system = locale.region?.identifier
        let country = Streaming.country(
            override: LocalPreferences.shared.streamingRegion, region: region, system: system,
        )
        let market = Streaming.country(override: CatalogRegion.automatic, region: region, system: system)
        let query = current.wrappedValue
        let scope = query.source.usesRegion ? CatalogRegion.label(region, locale: locale) : query.trendingWindow
        let filters = BrowseFilterMenu(
            filters: current.filters, editor: $editor, locale: locale, category: query.category, country: country,
            showAll: { if layout.wideBrowse { inspecting = true } else { showingFilters = true } },
        )
        let wide = layout.wideBrowse
        let parts = query.filters.isActive ? filters.summary : []
        let category = BrowseCategoryMenu(query: current, scope: scope, parts: parts, wide: wide)
        NavigationStack {
            ZStack {
                ForEach(kind == .movie ? [films, shows] : [shows, films], id: \.category.kind) { selection in
                    grid(selection)
                }
            }
            .scrollEdgeEffectStyle(wide ? .hard : layout.groupedBrowse ? .soft : nil, for: .top)
            .overlayPreferenceValue(PickerAnchor.self) { anchor in
                GeometryReader { proxy in
                    if let anchor, !layout.groupedBrowse {
                        BrowseMediaPicker(kind: $kind)
                            .frame(maxWidth: 420)
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            .padding(.bottom, 16)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { pickerHeight = $0 }
                            .position(proxy[anchor])
                    }
                }
            }
            .navigationTitle(Text("Browse", tableName: "Browse"))
            .toolbar(removing: sizeClass == .regular ? .title : nil)
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if !layout.groupedBrowse {
                    ToolbarItem(placement: wide ? .topBarLeading : .principal) {
                        category.menuStyle(.button).buttonStyle(.plain).hoverEffect(.highlight)
                    }
                    .sharedBackgroundVisibility(.hidden)
                    ToolbarItem(placement: .topBarTrailing) {
                        if inspecting {
                            Button { inspecting = false } label: {
                                Label { Text("Close Filters", tableName: "Browse") } icon: {
                                    Image(systemName: "xmark")
                                }
                            }
                            .accessibilityIdentifier("browse.closeFilters")
                        } else { filters }
                    }
                }
            }
            .safeAreaBar(edge: .top, spacing: 0) {
                if layout.groupedBrowse {
                    let picker = BrowseMediaPicker(kind: $kind)
                        .background { BrowseMediaPicker.tapTargets($kind).padding(.vertical, -12) }
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 16) {
                            category.fixedSize()
                            picker.frame(minWidth: 240, maxWidth: 420)
                            filters.fixedSize()
                        }
                        VStack(spacing: 12) {
                            HStack {
                                category
                                Spacer()
                                filters
                            }
                            picker.frame(maxWidth: 420)
                        }
                    }
                    .buttonStyle(.glass)
                    .padding(.horizontal, PosterGridLayout.regularInset)
                    .padding(.bottom, 12)
                }
            }
            .preference(key: SheetPresented.self, value: editor != nil || showingFilters)
            .inspector(isPresented: $inspecting) {
                if inspecting {
                    BrowseFilterEditor(selection: current, country: country, market: market, live: true)
                        .id(kind)
                        .inspectorColumnWidth(min: 320, ideal: 365, max: 430)
                }
            }
            .sheet(isPresented: $showingFilters) {
                BrowseFilterEditor(selection: current, country: country, market: market, live: false)
            }
            .onChange(of: wide) { if !wide { inspecting = false } }
            .sheet(item: $editor) { filters.editorContent($0) }
            .onChange(of: market) {
                films.filters.certification = nil
                films.filters.certificationCountry = films.filters.releaseTypes.isEmpty ? nil : market
                showingFilters = false
            }
            .onChange(of: country) {
                films.filters.changeCountry(to: country)
                shows.filters.changeCountry(to: country)
                editor = nil
                showingFilters = false
            }
        }
    }

    private func grid(_ selection: BrowseSelection) -> some View {
        let media = selection.category.kind
        let active = kind == media
        return CatalogCollection(
            category: selection.source, region: region,
            filters: selection.filters,
            active: active, pickerHeight: layout.groupedBrowse ? 0 : pickerHeight,
            media: $kind, tvWarmup: tvWarmup,
        )
        .animation(reduceMotion ? nil : .artworkFade) { view in
            view.opacity(active ? 1 : 0)
        }
        .allowsHitTesting(active)
        .accessibilityHidden(!active)
    }
}
